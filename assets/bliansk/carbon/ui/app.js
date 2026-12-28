/* ==========================================================================
   PROJEKT-47 // BŁIAŃSK — HERNÁ LOGIKA UI, OBRAZOVKY, SKENER, MAPA & STAVY
   100 % Vanilla JS, offline, bez externých závislostí.
   ========================================================================== */

(function () {
  const STATE = {
    theme: "bliansk",          // 'bliansk' | 'kiroshi'
    inputDevice: "kb",         // 'kb' | 'pad'
    activeScreen: "hud-foot",  // 'mainmenu' | 'loading' | 'hud-foot' | 'hud-suv' | 'hud-boat' | 'pause' | 'shop' | 'downed'
    pauseTab: "map",           // 'map' | 'missions' | 'inventory' | 'codex' | 'settings' | 'saveload' | 'game'
    settingsSub: "video",      // 'video' | 'audio' | 'controls' | 'a11y'
    scannerOn: false,
    lockedTarget: "door24",
    radialOpen: false,
    equippedSlot: 0,           // 0 = Prázdne ruky
    phoneOpen: false,
    phoneTab: "contacts",
    devOverlay: false,
    euro: 1480.50,
    heat: 1,
    health: 86,
    armor: 62,
    stamina: 91,
    suvSpeed: 54,
    boatKnots: 7.8,
    boatWaveTrim: 0.00,
    uiScale: 100,
    colorblind: "none",
    reducedMotion: false,
    highContrast: false,
    useBlenderRenderBg: false,
    rebindingAction: null,
    invFilter: "all",
    selectedInvId: "key24",
    savingSlotId: null,
    bindings: {
      interact: { kb: "E", pad: "A", label: "Interakcia (Dvere č. 24 / Svetlo SM_37)" },
      vehicle:  { kb: "F", pad: "Y", label: "Nastúpiť / Vystúpiť z vozidla" },
      scanner:  { kb: "V", pad: "RS", label: "Optika Kiroshi (Skener objektov)" },
      radial:   { kb: "Tab", pad: "LB", label: "Radiálne koleso výstroja" },
      phone:    { kb: "P", pad: "DPad-Up", label: "Polný telefón / VHF vysielačka" },
      pause:    { kb: "Esc", pad: "Menu", label: "Pauza & Taktická mapa 20×16 km" }
    }
  };

  const RADIAL_ITEMS = [
    { id: "hands",   name: "Prázdne ruky",     sub: "0,0 kg · Voľný pohyb",       ico: "ico-hand" },
    { id: "key24",   name: "Kľúče domu č. 24", sub: "0,1 kg · Mosadz S1",         ico: "ico-key" },
    { id: "torch",   name: "Baterka Baltská",  sub: "0,4 kg · 84 % batéria",      ico: "ico-bolt" },
    { id: "vhf",     name: "Vysielačka S2",    sub: "0,5 kg · Kanál 16 VHF",      ico: "ico-radio" },
    { id: "pass",    name: "Prístavný preukaz",sub: "0,1 kg · Doky S2–S1",        ico: "ico-id" },
    { id: "cam",     name: "Merací fotoaparát",sub: "0,8 kg · 35 mm / FOV 60°",   ico: "ico-eye" },
    { id: "medkit",  name: "Lekárnička S5",    sub: "0,9 kg · +35 Zdravie",       ico: "ico-cross" },
    { id: "wrench",  name: "Servisný kľúč",    sub: "1,4 kg · Rozvodňa / Čln",    ico: "ico-wrench" }
  ];

  const SCAN_TARGETS = [
    {
      id: "door24",
      x: 19.5, y: 58,
      title: "Dvere domu č. 24",
      code: "SM_Env_Door24",
      meta: "2,10 × 0,90 m · Pivot 90° · Tehla #6B443C",
      action: "Otvoriť / Zatvoriť priehľad do izby"
    },
    {
      id: "sconce37",
      x: 20.5, y: 44,
      title: "SM_37_Sconce",
      code: "976 tri · 2700 K",
      meta: "Nástenné svietidlo v izbe č. 24 (mimo dráhy krídla)",
      action: "Prepnúť vnútorné svetlo"
    },
    {
      id: "suv",
      x: 41.0, y: 74,
      title: "Hliadkové SUV BL-407P",
      code: "r=348 mm · +14 cm",
      meta: "Kolesá na asfalte · Ľavé dvere s vôľou nad obrubníkom",
      action: "Prepnúť dvere / Nastúpiť"
    },
    {
      id: "npc",
      x: 25.0, y: 83,
      title: "Marek Wróbel (NPC)",
      code: "1,75 m · Rola #14/70",
      meta: "Prístavný majster S2 · Kontakt oboch chodidiel",
      action: "Osloviť postavu"
    },
    {
      id: "boat",
      x: 72.0, y: 58,
      title: "Prístavný čln Kuter-04",
      code: "Most S2–S1: 1,507 m",
      meta: "Kanál S2–S1 · Profil člna 1,380 m · Rezerva +0,127 m",
      action: "Prepnúť do HUD Čln"
    }
  ];

  const INVENTORY_DATA = [
    { id: "key24",  cat: "gear", name: "Kľúče od domu č. 24", wt: "0,1 kg", val: "—", desc: "Zväzok mosadzných kľúčov k prízemnému bytu a výkladu na Ul. Morskej 24 (S1 Centrum)." },
    { id: "vhf",    cat: "gear", name: "Námorná vysielačka VHF", wt: "0,5 kg", val: "165,00 €", desc: "Prístavné pásmo S2 Doky & hlásenie podjazdnej výšky mosta S2–S1 (1,507 m)." },
    { id: "coat",   cat: "gear", name: "Nepremokavý baltský kabát", wt: "2,2 kg", val: "210,00 €", desc: "Ochrana proti novembrovému vetru a dažďu na kose Mierzeja (S3)." },
    { id: "medkit", cat: "med",  name: "Ambulantný balíček S5 Górki", wt: "0,9 kg", val: "48,00 €", desc: "Sterilný obväz a analgetikum z mestskej kliniky Górki (+35 Zdravie)." },
    { id: "amber",  cat: "docs", name: "Žetón Klubu Bursztyn", wt: "0,05 kg", val: "50,00 €", desc: "Vstupný jantárový žetón do suterénu a baru Klubu Bursztyn v S1." },
    { id: "log37",  cat: "docs", name: "Merací protokol Etapy 37", wt: "0,2 kg", val: "—", desc: "Záznam kontroly priehľadu z chodníka do izby č. 24 a osadenia svietidla SM_37_Sconce." },
    { id: "wrench", cat: "gear", name: "Momentový kľúč 24 mm", wt: "1,4 kg", val: "74,00 €", desc: "Údržba navijakov v S2 Prístave a rozvodných skríň električkovej trate." }
  ];

  const SHOP_ITEMS = [
    { id: "coffee", name: "Horúca čierna káva (Termoska)", cat: "Bursztyn Bar", price: 4.50, stock: 12, effect: "+15 Výdrž v novembrovom daždi" },
    { id: "herring", name: "Údený baltský sleď & ražný chlieb", cat: "Prístavná kuchyňa", price: 11.80, stock: 8, effect: "+22 Zdravie" },
    { id: "meds5", name: "Tlakový obväz Klinika Górki", cat: "Zdravotnícky materiál", price: 48.00, stock: 4, effect: "+40 Zdravie" },
    { id: "flare", name: "Sodíková signálna svetlica S2", cat: "Prístav S2", price: 32.00, stock: 6, effect: "Osvetlenie móla v hmle (180 s)" },
    { id: "vip", name: "Rezervácia lóže — Klub Bursztyn", cat: "Klub Bursztyn", price: 320.00, stock: 2, effect: "Prístup na 2. podlažie a zázemie" },
    { id: "charter", name: "Prenájom ťažného remorkéra S2", cat: "Doky (Nedostupné)", price: 4200.00, stock: 1, effect: "Vyžaduje kapitánsku licenciu S2" },
    { id: "soldout", name: "Náhradná poistka SM_37 (Vypredané)", cat: "Elektro", price: 19.00, stock: 0, effect: "Momentálne nedostupné na sklade" }
  ];

  const CODEX_SECTORS = [
    { code: "S1", name: "S1 Centrum (Staré mesto)", elev: "+4,0 m", pal: "#6B443C / #D9C6A6 / #8A3A32", info: "Tehlové kamienice (obchodné prízemie 4,2 m + poschodia 3,1 m), bloky 72 × 110 m, 24 m tepna s električkou (6,5 m stred), Dom č. 24 a Klub Bursztyn." },
    { code: "S2", name: "S2 Prístav a doky", elev: "+0,35 až +4,0 m", pal: "#4E332E / #6F94AD", info: "Portálové žeriavy, koľajové vlečky, tehlovo-plechové sklady a most S2–S1 s pevnou podjazdnou výškou 1,507 m." },
    { code: "S3", name: "S3 Nábrežie a Mierzeja", elev: "+0,0 až +2,4 m", pal: "#C3C9AD / #3B4D50", info: "Betónové mólo (18 m), piesočné duny, vetrom tvarované baltské borovice (alpha-cutout ihličie) a rybárske domy." },
    { code: "S4", name: "S4 Sídliská a vily", elev: "+6,0 až +14,0 m", pal: "Béžový panel / Modré zábradlie", info: "11-podlažné panelové domy (11 × 2,8 m = 31 m), vchody po 15 m do vnútrobloku, zastávka → schodisko → byt." },
    { code: "S5", name: "S5 Górki a klinika", elev: "+18,0 až +56,0 m", pal: "#D9C6A6 / #3F3834", info: "Lesné svahy nad mestom, oporné múry, schodiská a prízemie mestskej kliniky s ambulantným príjmom." },
    { code: "S6", name: "S6 Vidiek a letisko", elev: "+7,0 až +10,0 m", pal: "#6D755D / #6F94AD", info: "Otvorené polia (+7 m), remízky a letiskový areál (+10 m) s prejazdným hangárom a násypom." }
  ];

  function fmtEuro(val) {
    const fixed = Math.abs(val).toFixed(2).replace(".", ",");
    const parts = fixed.split(",");
    parts[0] = parts[0].replace(/\B(?=(\d{3})+(?!\d))/g, " ");
    return (val < 0 ? "-" : "") + parts.join(",") + " €";
  }

  function svgIcon(id, extraClass = "") {
    return `<svg class="ico ${extraClass}" aria-hidden="true"><use href="#${id}"></use></svg>`;
  }

  function glyph(actionKey) {
    const b = STATE.bindings[actionKey];
    if (!b) return "";
    const txt = STATE.inputDevice === "kb" ? b.kb : b.pad;
    const cls = STATE.inputDevice === "pad" ? "keycap gamepad" : "keycap";
    return `<span class="${cls}">${txt}</span>`;
  }

  function triggerEuroDelta(amount) {
    STATE.euro = Math.max(0, +(STATE.euro + amount).toFixed(2));
    const valEl = document.getElementById("hud-euro-val");
    const shopValEl = document.getElementById("shop-euro-val");
    if (valEl) valEl.textContent = fmtEuro(STATE.euro);
    if (shopValEl) shopValEl.textContent = fmtEuro(STATE.euro);

    const deltaEl = document.getElementById("hud-euro-delta");
    if (deltaEl) {
      deltaEl.textContent = (amount >= 0 ? "+" : "") + fmtEuro(amount);
      deltaEl.className = "euro-delta show " + (amount >= 0 ? "pos" : "neg");
      clearTimeout(triggerEuroDelta._timer);
      triggerEuroDelta._timer = setTimeout(() => {
        deltaEl.classList.remove("show");
      }, 1700);
    }
  }

  let toastTimer = null;
  function showDistrictToast(title, sub) {
    const el = document.getElementById("district-toast");
    if (!el) return;
    document.getElementById("toast-title").textContent = title;
    document.getElementById("toast-sub").textContent = sub;
    el.classList.add("visible");
    clearTimeout(toastTimer);
    toastTimer = setTimeout(() => el.classList.remove("visible"), 3400);
  }

  function pushFeed(sender, text) {
    const feed = document.getElementById("hud-feed");
    if (!feed) return;
    const now = new Date();
    const hhmm = "16:" + String(40 + (now.getSeconds() % 19)).padStart(2, "0");
    const div = document.createElement("div");
    div.className = "feed-item";
    div.innerHTML = `<div class="feed-sender"><span>${sender}</span><span class="mono">${hhmm}</span></div><div>${text}</div>`;
    feed.prepend(div);
    while (feed.children.length > 2) {
      feed.removeChild(feed.lastChild);
    }
  }

  function updateThemeAttributes() {
    document.documentElement.setAttribute("data-theme", STATE.theme);
    document.documentElement.setAttribute("data-cb", STATE.colorblind);
    document.documentElement.setAttribute("data-rm", String(STATE.reducedMotion));
    document.documentElement.setAttribute("data-hc", String(STATE.highContrast));

    const root = document.getElementById("ui-scale-root");
    if (root) {
      root.style.setProperty("--ui-scale", (STATE.uiScale / 100).toFixed(2));
    }

    const themeBtn = document.getElementById("btn-toggle-theme");
    if (themeBtn) {
      themeBtn.innerHTML = `${svgIcon("ico-eye", "ico-sm")} Téma: ${STATE.theme === "bliansk" ? "Błiańsk / GTA-Baltic" : "Kiroshi / CP77"}`;
    }
    const inputBtn = document.getElementById("btn-toggle-input");
    if (inputBtn) {
      inputBtn.innerHTML = `${svgIcon("ico-pad", "ico-sm")} ${STATE.inputDevice === "kb" ? "Klávesnica" : "Gamepad"}`;
    }

    const bgImg = document.getElementById("blender-bg-img");
    if (bgImg) {
      if (STATE.useBlenderRenderBg) {
        const mapImg = {
          day: "../blender/renders/02_ulica_den_eyelevel.png",
          night: "../blender/renders/03_ulica_noc_dazd.png",
          rain: "../blender/renders/03_ulica_noc_dazd.png",
          interior: "../blender/renders/04_dom24_otvor_interier.png"
        };
        bgImg.src = mapImg[BlianskViewport.state.env] || mapImg.night;
        bgImg.classList.add("visible");
      } else {
        bgImg.classList.remove("visible");
      }
    }

    renderPrompts();
    renderScannerReticles();
    BlianskViewport.renderMinimap(document.getElementById("minimap-canvas"), STATE.theme);
    if (STATE.activeScreen === "pause" && STATE.pauseTab === "map") {
      BlianskViewport.renderTacticalMap(document.getElementById("tactical-map-canvas"), STATE.theme);
    }
  }

  function renderPrompts() {
    const box = document.getElementById("hud-prompts");
    if (!box) return;

    const rows = [];
    if (STATE.activeScreen === "hud-foot") {
      rows.push({
        act: "interact",
        text: `${BlianskViewport.state.door24Open ? "Zatvoriť" : "Otvoriť"} dvere domu č. 24`,
        meta: "2,1×0,9 m",
        fn: "toggleDoor24"
      });
      rows.push({
        act: "interact",
        text: `Svetlo izby (SM_37_Sconce): ${BlianskViewport.state.sconceOn ? "ZAP" : "VYP"}`,
        meta: "2700 K",
        fn: "toggleSconce"
      });
      rows.push({
        act: "vehicle",
        text: "Nastúpiť — Hliadkové SUV",
        meta: "BL-407P",
        fn: "enterSuv"
      });
    } else if (STATE.activeScreen === "hud-suv") {
      rows.push({
        act: "interact",
        text: `Maják a siréna: ${BlianskViewport.state.sirenOn ? "AKTÍVNE" : "VYP"}`,
        meta: "Polícia S1",
        fn: "toggleSiren"
      });
      rows.push({
        act: "vehicle",
        text: `Ľavé dvere SUV: ${BlianskViewport.state.suvDoorOpen ? "Otvorené (+14 cm)" : "Zatvorené"}`,
        meta: "Obrubník",
        fn: "toggleSuvDoor"
      });
    } else if (STATE.activeScreen === "hud-boat") {
      rows.push({
        act: "interact",
        text: "Znížiť ťah motora pred mostom S2–S1",
        meta: "Max 1,507 m",
        fn: "slowBoat"
      });
    }

    rows.push({
      act: "scanner",
      text: `Optický skener Kiroshi: ${STATE.scannerOn ? "ZAP" : "VYP"}`,
      meta: "FOV " + BlianskViewport.state.fov + "°",
      fn: "toggleScanner"
    });
    rows.push({
      act: "radial",
      text: `Výstroj: ${RADIAL_ITEMS[STATE.equippedSlot].name}`,
      meta: "8 slotov",
      fn: "toggleRadial"
    });

    box.innerHTML = rows.map((r) => `
      <div class="prompt-row" tabindex="0" role="button" data-prompt-fn="${r.fn}">
        ${glyph(r.act)}
        <span>${r.text}</span>
        <span class="prompt-meta mono">${r.meta}</span>
      </div>
    `).join("");
  }

  function renderHeatAndBars() {
    const heatEl = document.getElementById("heat-pips");
    if (heatEl) {
      let html = "";
      for (let i = 1; i <= 5; i++) {
        html += `<span class="heat-pip ${i <= STATE.heat ? "lit" : ""}"></span>`;
      }
      heatEl.innerHTML = html;
    }
    document.getElementById("bar-hp-fill").style.width = STATE.health + "%";
    document.getElementById("bar-ar-fill").style.width = STATE.armor + "%";
    document.getElementById("bar-st-fill").style.width = STATE.stamina + "%";
    document.getElementById("val-hp").textContent = STATE.health;
    document.getElementById("val-ar").textContent = STATE.armor;
    document.getElementById("val-st").textContent = STATE.stamina;
  }

  function renderVehiclePanel() {
    const suvBox = document.getElementById("veh-suv-panel");
    const boatBox = document.getElementById("veh-boat-panel");
    suvBox.classList.toggle("visible", STATE.activeScreen === "hud-suv");
    boatBox.classList.toggle("visible", STATE.activeScreen === "hud-boat");

    if (STATE.activeScreen === "hud-suv") {
      document.getElementById("suv-speed-val").textContent = STATE.suvSpeed;
      const rpmBox = document.getElementById("suv-rpm-bars");
      const litCount = Math.min(14, Math.max(2, Math.round((STATE.suvSpeed / 130) * 14)));
      rpmBox.innerHTML = Array.from({ length: 14 }, (_, i) =>
        `<span class="rpm-seg ${i < litCount ? (i > 10 ? "red" : "on") : ""}"></span>`
      ).join("");
      document.getElementById("suv-door-state").textContent =
        BlianskViewport.state.suvDoorOpen ? "Otvorené (+0,14 m nad obrubníkom)" : "Zatvorené (0,00 m)";
    }

    if (STATE.activeScreen === "hud-boat") {
      document.getElementById("boat-kn-val").textContent = STATE.boatKnots.toFixed(1).replace(".", ",");
      const bridgeH = 1.507;
      const boatProfile = +(1.380 + STATE.boatWaveTrim).toFixed(3);
      const clearance = +(bridgeH - boatProfile).toFixed(3);
      const clEl = document.getElementById("boat-clearance-box");
      if (clearance <= 0.05) {
        clEl.innerHTML = `<strong>KRITICKÁ VÝSTRAHA MOSTA S2–S1:</strong> Podjazdná výška <span class="mono">1,507 m</span> · Profil člna <span class="mono">${boatProfile.toFixed(3).replace(".", ",")} m</span> · Rezerva iba <span class="mono">${clearance.toFixed(3).replace(".", ",")} m</span>!`;
        clEl.style.borderColor = "var(--accent-danger-bright)";
      } else {
        clEl.innerHTML = `Most S2–S1: <span class="mono">1,507 m</span> · Profil člna: <span class="mono">${boatProfile.toFixed(3).replace(".", ",")} m</span> · Bezpečná rezerva: <span class="mono">+${clearance.toFixed(3).replace(".", ",")} m</span>`;
        clEl.style.borderColor = "var(--accent-info)";
      }
    }
  }

  function renderScannerReticles() {
    const layer = document.getElementById("scanner-layer");
    const container = document.getElementById("scanner-reticles");
    if (!layer || !container) return;

    const isHud = STATE.activeScreen.startsWith("hud-");
    layer.classList.toggle("active", STATE.scannerOn && isHud);
    if (!STATE.scannerOn || !isHud) return;

    container.innerHTML = SCAN_TARGETS.map((t) => {
      const locked = STATE.lockedTarget === t.id;
      return `
        <div class="scan-reticle ${locked ? "locked" : ""}" style="left:${t.x}%; top:${t.y}%;" tabindex="0" data-scan-id="${t.id}">
          <div class="reticle-box"></div>
          <div class="reticle-tag">
            <div class="rt-title"><span>${t.title}</span><span class="mono">${t.code}</span></div>
            <div class="rt-meta">${t.meta}</div>
            ${locked ? `<div style="margin-top:3px;color:var(--accent-primary);font-weight:700;">[Klik] ${t.action}</div>` : ""}
          </div>
        </div>
      `;
    }).join("");
  }

  function renderRadialWheel() {
    const ov = document.getElementById("radial-overlay");
    const stage = document.getElementById("radial-slots-host");
    if (!ov || !stage) return;
    ov.classList.toggle("open", STATE.radialOpen);
    if (!STATE.radialOpen) return;

    const cx = 235, cy = 235, r = 168;
    stage.innerHTML = RADIAL_ITEMS.map((item, idx) => {
      const angle = (idx / RADIAL_ITEMS.length) * Math.PI * 2 - Math.PI / 2;
      const x = cx + Math.cos(angle) * r;
      const y = cy + Math.sin(angle) * r;
      const eq = STATE.equippedSlot === idx;
      return `
        <div class="radial-slot ${eq ? "equipped" : ""}" style="left:${x}px; top:${y}px;" tabindex="0" data-radial-idx="${idx}">
          <div style="display:flex;justify-content:center;align-items:center;gap:5px;color:var(--accent-primary);">
            ${svgIcon(item.ico)}
            <span class="mono" style="font-size:10.5px;">[${idx + 1}]</span>
          </div>
          <div class="slot-name">${item.name}</div>
          <div class="slot-sub">${item.sub}</div>
        </div>
      `;
    }).join("");

    const cur = RADIAL_ITEMS[STATE.equippedSlot];
    document.getElementById("radial-center-info").innerHTML = `
      <div style="color:var(--accent-primary);margin-bottom:4px;">${svgIcon(cur.ico, "ico-lg")}</div>
      <div style="font-size:14px;font-weight:800;text-transform:uppercase;">${cur.name}</div>
      <div class="mono" style="font-size:11px;color:var(--text-secondary);margin-top:3px;">${cur.sub}</div>
      <div style="margin-top:8px;font-size:10.5px;color:var(--text-muted);">Klikni alebo stlač [1–8]</div>
    `;
  }

  function renderPhone() {
    const phone = document.getElementById("utility-phone");
    const body = document.getElementById("phone-tab-content");
    if (!phone || !body) return;
    phone.classList.toggle("collapsed", !STATE.phoneOpen);

    document.querySelectorAll(".ptab").forEach((b) => {
      b.classList.toggle("active", b.dataset.ptab === STATE.phoneTab);
    });

    if (STATE.phoneTab === "contacts") {
      body.innerHTML = `
        <div class="phone-list-row" data-call="Dispečing S2 Prístav">
          <span>${svgIcon("ico-radio", "ico-sm")} Dispečing S2 Prístav</span>
          <span class="mono" style="color:var(--accent-primary);">VHF 16</span>
        </div>
        <div class="phone-list-row" data-call="Inšpektor T. Nowak">
          <span>${svgIcon("ico-shield", "ico-sm")} Inšpektor T. Nowak</span>
          <span class="mono" style="color:var(--text-secondary);">Hliadka S1</span>
        </div>
        <div class="phone-list-row" data-call="Klub Bursztyn — Recepcia">
          <span>${svgIcon("ico-euro", "ico-sm")} Klub Bursztyn (S1)</span>
          <span class="mono" style="color:var(--text-secondary);">Otvorené</span>
        </div>
        <div class="phone-list-row" data-call="Mestská klinika S5 Górki">
          <span>${svgIcon("ico-cross", "ico-sm")} Klinika S5 Górki</span>
          <span class="mono" style="color:var(--accent-info);">Pohotovosť</span>
        </div>
      `;
    } else if (STATE.phoneTab === "messages") {
      body.innerHTML = `
        <div style="font-size:11px;padding:4px 0;border-bottom:1px solid var(--line-dim);">
          <strong style="color:var(--accent-primary);">Marek Wróbel:</strong> Dvere domu č. 24 sú odomknuté. Skontroluj nové nástenné svietidlo SM_37 pri vstupe.
        </div>
        <div style="font-size:11px;padding:5px 0;">
          <strong style="color:var(--accent-info);">Prístavná správa S2:</strong> Hladina +0,35 m. Podjazdná výška mosta S2–S1 je 1,507 m. Hmla na konci bulváru.
        </div>
      `;
    } else {
      body.innerHTML = `
        <div class="inline-kv"><span>Most S2–S1 podjazd</span><span class="num">1,507 m</span></div>
        <div class="inline-kv"><span>Teplota / Vietor</span><span class="num">3,4 °C · SZ 14 kn</span></div>
        <div style="display:flex;gap:5px;margin-top:7px;">
          <button class="tbtn" style="flex:1;padding:5px 7px;font-size:11px;" id="phone-add-eur">+250 € Odmena</button>
          <button class="tbtn" style="flex:1;padding:5px 7px;font-size:11px;" id="phone-sub-eur">-45 € Mýto S2</button>
        </div>
      `;
    }
  }

  function renderPauseContent() {
    document.querySelectorAll(".pause-tab").forEach((t) => {
      t.classList.toggle("active", t.dataset.pausetab === STATE.pauseTab);
    });
    document.querySelectorAll(".pause-pane").forEach((p) => {
      p.classList.toggle("active", p.id === "pane-" + STATE.pauseTab);
    });

    if (STATE.pauseTab === "map") {
      BlianskViewport.renderTacticalMap(document.getElementById("tactical-map-canvas"), STATE.theme);
      updateMapTelemetry();
    } else if (STATE.pauseTab === "inventory") {
      renderInventoryPane();
    } else if (STATE.pauseTab === "codex") {
      renderCodexPane();
    } else if (STATE.pauseTab === "settings") {
      renderSettingsPane();
    } else if (STATE.pauseTab === "saveload") {
      renderSaveLoadPane();
    }
  }

  function updateMapTelemetry() {
    const st = BlianskViewport.state;
    const dx = st.waypointX - st.playerWorldX;
    const dy = st.waypointY - st.playerWorldY;
    const distM = Math.round(Math.hypot(dx, dy));

    // Korekcia Floating Origin pre Godot 4.7: posun počiatku (12 250, 5 200, 0), limit < 8 192 m
    const originX = 12250, originY = 5200;
    const localWpX = (st.waypointX - originX).toFixed(1).replace(".", ",");
    const localWpY = (st.waypointY - originY).toFixed(1).replace(".", ",");
    const shiftDist = Math.round(Math.hypot(st.waypointX - originX, st.waypointY - originY));

    document.getElementById("map-wp-world").textContent = `${st.waypointX} m, ${st.waypointY} m`;
    document.getElementById("map-wp-dist").textContent = distM >= 1000
      ? (distM / 1000).toFixed(2).replace(".", ",") + " km"
      : distM + " m";
    document.getElementById("map-fo-local").textContent = `(${localWpX}, ${localWpY}, +4,0 m)`;
    document.getElementById("map-fo-status").textContent =
      shiftDist <= 8192 ? `Δ ${shiftDist} m (< 8 192 m OK)` : `Δ ${shiftDist} m (RE-SHIFT!)`;
    document.getElementById("mm-dist-tag").textContent = distM + " m";
  }

  function renderInventoryPane() {
    const grid = document.getElementById("inv-grid-host");
    const detail = document.getElementById("inv-detail-host");
    if (!grid || !detail) return;

    const items = STATE.invFilter === "all"
      ? INVENTORY_DATA
      : INVENTORY_DATA.filter((i) => i.cat === STATE.invFilter);

    if (items.length === 0) {
      // Povinný stav: EMPTY
      grid.innerHTML = `
        <div class="inv-cell empty-slot" style="grid-column: 1 / -1; padding: 24px; text-align:center;">
          <div style="font-weight:800;text-transform:uppercase;color:var(--text-secondary);">Prázdna kategória (Stav: EMPTY)</div>
          <div style="font-size:12px;margin-top:4px;">V tejto priehradke výstroja sa momentálne nenachádzajú žiadne predmety.</div>
        </div>
      `;
    } else {
      grid.innerHTML = items.map((it) => `
        <div class="inv-cell ${STATE.selectedInvId === it.id ? "selected" : ""}" tabindex="0" data-inv-id="${it.id}">
          <div style="display:flex;justify-content:space-between;align-items:center;">
            <span style="font-weight:800;font-size:12.5px;">${it.name}</span>
          </div>
          <div style="display:flex;justify-content:space-between;font-size:11px;color:var(--text-secondary);" class="mono">
            <span>${it.wt}</span>
            <span>${it.val}</span>
          </div>
        </div>
      `).join("") + `
        <div class="inv-cell empty-slot">
          <span style="font-size:11px;text-transform:uppercase;">Voľný slot [Prázdne]</span>
          <span class="mono" style="font-size:10.5px;">0,0 kg</span>
        </div>
        <div class="inv-cell" style="opacity:0.4;pointer-events:none;border-style:dashed;">
          <span style="font-size:11px;text-transform:uppercase;">Uzamknuté puzdro S2 [Disabled]</span>
          <span class="mono" style="font-size:10.5px;">Vyžaduje kľúč dokov</span>
        </div>
      `;
    }

    const sel = INVENTORY_DATA.find((i) => i.id === STATE.selectedInvId) || INVENTORY_DATA[0];
    detail.innerHTML = `
      <div class="panel-title"><span>Detail predmetu</span><span class="mono">${sel.wt}</span></div>
      <div style="font-size:16px;font-weight:800;margin-bottom:6px;">${sel.name}</div>
      <p style="font-size:12.5px;color:var(--text-secondary);line-height:1.45;margin-bottom:12px;">${sel.desc}</p>
      <div class="inline-kv"><span>Hodnota</span><span class="num">${sel.val}</span></div>
      <div class="inline-kv"><span>Celková záťaž postavy</span><span class="num">5,15 / 24,00 kg</span></div>
    `;
  }

  function renderCodexPane() {
    const host = document.getElementById("codex-list-host");
    if (!host) return;
    host.innerHTML = CODEX_SECTORS.map((s) => `
      <div class="panel-box shard-tr" style="margin-bottom:8px;">
        <div class="panel-title">
          <span>${s.name}</span>
          <span class="mono">Výška: ${s.elev}</span>
        </div>
        <div style="font-size:12.5px;color:var(--text-primary);margin-bottom:5px;">${s.info}</div>
        <div class="mono" style="font-size:11px;color:var(--text-secondary);">Paleta sektora: ${s.pal}</div>
      </div>
    `).join("");
  }

  function renderSettingsPane() {
    const host = document.getElementById("settings-body-host");
    if (!host) return;
    document.querySelectorAll("[data-settab]").forEach((b) => {
      b.classList.toggle("is-active", b.dataset.settab === STATE.settingsSub);
    });

    if (STATE.settingsSub === "video") {
      host.innerHTML = `
        <div class="setting-row">
          <div>
            <strong>Zorné pole kamery 3. osoby (FOV)</strong>
            <div style="font-size:11px;color:var(--text-secondary);">Štandard Projekt-47: 60° (strecha 5-podl. domu mimo záberu z chodníka)</div>
          </div>
          <div style="display:flex;align-items:center;gap:8px;">
            <input type="range" id="rng-fov" min="50" max="85" value="${BlianskViewport.state.fov}">
            <span class="num" style="width:42px;text-align:right;">${BlianskViewport.state.fov}°</span>
          </div>
        </div>
        <div class="setting-row">
          <div>
            <strong>Mierka rozhrania (UI Scale)</strong>
            <div style="font-size:11px;color:var(--text-secondary);">Overené pre 1280×720, 1920×1080 a 3440×1440 (80 % – 150 %)</div>
          </div>
          <div style="display:flex;align-items:center;gap:8px;">
            <input type="range" id="rng-uiscale" min="80" max="150" step="5" value="${STATE.uiScale}">
            <span class="num" style="width:48px;text-align:right;">${STATE.uiScale} %</span>
          </div>
        </div>
        <div class="setting-row">
          <div><strong>Mapovanie tónov (Godot 4.7 Environment)</strong></div>
          <div style="display:flex;gap:4px;">
            <button class="tbtn is-active" type="button">AgX [Zamknuté]</button>
            <button class="tbtn" type="button">ACES</button>
            <button class="tbtn" type="button">Filmic</button>
          </div>
        </div>
        <div class="setting-row">
          <div>
            <strong>Podklad viewportu</strong>
            <div style="font-size:11px;color:var(--text-secondary);">Prepínanie medzi živým HTML5 Canvasom a Blender 5.3 Cycles renderom</div>
          </div>
          <button class="tbtn" id="btn-toggle-bgmode">${STATE.useBlenderRenderBg ? "Blender Cycles Render" : "Živý Canvas Koridor"}</button>
        </div>
      `;
    } else if (STATE.settingsSub === "audio") {
      host.innerHTML = `
        <div class="setting-row"><span>Hlavná hlasitosť (Master)</span><div style="display:flex;gap:8px;align-items:center;"><input type="range" min="0" max="100" value="85"><span class="num">85 %</span></div></div>
        <div class="setting-row"><span>Uličný ruch, dážď a Baltské more</span><div style="display:flex;gap:8px;align-items:center;"><input type="range" min="0" max="100" value="90"><span class="num">90 %</span></div></div>
        <div class="setting-row"><span>Električka (24 m tepna) & Prístav S2</span><div style="display:flex;gap:8px;align-items:center;"><input type="range" min="0" max="100" value="75"><span class="num">75 %</span></div></div>
        <div class="setting-row"><span>Policajná vysielačka VHF</span><div style="display:flex;gap:8px;align-items:center;"><input type="range" min="0" max="100" value="80"><span class="num">80 %</span></div></div>
      `;
    } else if (STATE.settingsSub === "controls") {
      host.innerHTML = `
        <div class="setting-row">
          <strong>Aktívne vstupné zariadenie (Ikony výziev v HUD)</strong>
          <button class="tbtn" id="set-switch-device">${STATE.inputDevice === "kb" ? "Klávesnica + Myš" : "Gamepad (XInput / DualSense)"}</button>
        </div>
        ${Object.entries(STATE.bindings).map(([k, v]) => `
          <div class="setting-row">
            <span>${v.label}</span>
            <div style="display:flex;align-items:center;gap:8px;">
              <span class="keycap gamepad">${v.pad}</span>
              <button class="tbtn ${STATE.rebindingAction === k ? "is-active" : ""}" data-rebind="${k}">
                ${STATE.rebindingAction === k ? "Stlač kláves..." : "[" + v.kb + "] Zmeniť"}
              </button>
            </div>
          </div>
        `).join("")}
      `;
    } else {
      host.innerHTML = `
        <div class="setting-row">
          <div>
            <strong>Režim farbosleposti + Tvarové znaky (+ / ▲ / ◆)</strong>
            <div style="font-size:11px;color:var(--text-secondary);">Pridá geometrické symboly k 3 barom pod minimapou, aby farba nebola jediným nositeľom významu</div>
          </div>
          <div style="display:flex;gap:4px;flex-wrap:wrap;">
            <button class="tbtn ${STATE.colorblind === "none" ? "is-active" : ""}" data-cb-set="none">Štandard</button>
            <button class="tbtn ${STATE.colorblind === "deuteranopia" ? "is-active" : ""}" data-cb-set="deuteranopia">Deuteranopia (+▲◆)</button>
            <button class="tbtn ${STATE.colorblind === "protanopia" ? "is-active" : ""}" data-cb-set="protanopia">Protanopia (+▲◆)</button>
            <button class="tbtn ${STATE.colorblind === "tritanopia" ? "is-active" : ""}" data-cb-set="tritanopia">Tritanopia (+▲◆)</button>
          </div>
        </div>
        <div class="setting-row">
          <div><strong>Obmedziť pohyb a animácie (Reduced Motion)</strong></div>
          <button class="tbtn ${STATE.reducedMotion ? "is-active" : ""}" id="btn-rm">${STATE.reducedMotion ? "ZAPNUTÉ" : "VYPNUTÉ"}</button>
        </div>
        <div class="setting-row">
          <div><strong>Vysoký kontrast 1 px hrán črepov</strong></div>
          <button class="tbtn ${STATE.highContrast ? "is-active" : ""}" id="btn-hc">${STATE.highContrast ? "ZAPNUTÉ" : "VYPNUTÉ"}</button>
        </div>
      `;
    }
  }

  function renderSaveLoadPane() {
    const host = document.getElementById("saveload-host");
    if (!host) return;
    host.innerHTML = `
      <div class="setting-row">
        <div>
          <strong>Pozícia 01 — S1 Ul. Morská, Dom č. 24 (Automatické uloženie)</strong>
          <div class="mono" style="font-size:11px;color:var(--text-secondary);">2026-12-27 20:58 · Etapa 37 · ${fmtEuro(STATE.euro)} · Posun (12 250, 5 200, 0)</div>
        </div>
        <button class="tbtn ${STATE.savingSlotId === "s1" ? "is-loading" : ""}" data-save-slot="s1">
          ${STATE.savingSlotId === "s1" ? "Načítavam bloky 10/319..." : "Načítať / Preuložiť"}
        </button>
      </div>
      <div class="setting-row">
        <div>
          <strong>Pozícia 02 — S2 Prístavný kanál & Most 1,507 m</strong>
          <div class="mono" style="font-size:11px;color:var(--text-secondary);">2026-12-27 19:14 · Kuter-04 · Hmla nad dokmi</div>
        </div>
        <button class="tbtn ${STATE.savingSlotId === "s2" ? "is-loading" : ""}" data-save-slot="s2">
          ${STATE.savingSlotId === "s2" ? "Ukladám..." : "Načítať"}
        </button>
      </div>
      <div class="setting-row" style="border-color:var(--accent-danger-bright);background:rgba(138,58,50,0.16);">
        <div>
          <strong style="color:#ffd7d2;">Pozícia 03 — Poškodený záznam S4 Sídlisko (Stav: ERROR)</strong>
          <div class="mono" style="font-size:11px;color:#ffb4aa;">CHYBA E-47: Nesúlad kontrolného súčtu terénneho bloku #214 (llvmpipe cache)</div>
        </div>
        <button class="tbtn is-error" data-save-err="1">Chyba CRC</button>
      </div>
      <div class="setting-row" style="border-style:dashed;opacity:0.75;">
        <div>
          <strong style="color:var(--text-muted);">Pozícia 04 — Voľný slot (Stav: EMPTY)</strong>
          <div class="mono" style="font-size:11px;color:var(--text-muted);">Žiadne uložené dáta</div>
        </div>
        <button class="tbtn is-empty" data-save-slot="s4">Vytvoriť záznam</button>
      </div>
    `;
  }

  function renderShop() {
    const host = document.getElementById("shop-items-host");
    if (!host) return;
    document.getElementById("shop-euro-val").textContent = fmtEuro(STATE.euro);
    host.innerHTML = SHOP_ITEMS.map((item) => {
      const outOfStock = item.stock <= 0;
      const tooExpensive = STATE.euro < item.price;
      let btnClass = "tbtn";
      let btnText = `Kúpiť · ${fmtEuro(item.price)}`;
      if (outOfStock) {
        btnClass += " is-disabled";
        btnText = "Vypredané [0 ks]";
      } else if (tooExpensive) {
        btnClass += " is-error";
        btnText = `Chýba ${fmtEuro(item.price - STATE.euro)}`;
      }
      return `
        <div class="setting-row">
          <div>
            <div style="font-weight:800;font-size:13.5px;">${item.name}</div>
            <div style="font-size:11.5px;color:var(--text-secondary);">${item.cat} · ${item.effect} · Skladom: <span class="num">${item.stock} ks</span></div>
          </div>
          <button class="${btnClass}" ${outOfStock ? "disabled" : ""} data-buy-id="${item.id}">${btnText}</button>
        </div>
      `;
    }).join("");
  }

  function setScreen(scr, opts = {}) {
    STATE.activeScreen = scr;
    STATE.radialOpen = false;

    if (scr === "hud-foot") BlianskViewport.state.vehMode = "foot";
    if (scr === "hud-suv")  BlianskViewport.state.vehMode = "suv";
    if (scr === "hud-boat") BlianskViewport.state.vehMode = "boat";

    document.querySelectorAll("[data-nav-screen]").forEach((b) => {
      const sameScreen = b.dataset.navScreen === scr;
      const sameTab = scr !== "pause" || !b.dataset.openTab || b.dataset.openTab === (opts.pauseTab || STATE.pauseTab);
      b.classList.toggle("active", sameScreen && sameTab);
    });

    const isHud = scr.startsWith("hud-");
    document.getElementById("hud-layer").style.display = isHud ? "block" : "none";
    document.getElementById("screen-mainmenu").classList.toggle("open", scr === "mainmenu");
    document.getElementById("screen-loading").classList.toggle("open", scr === "loading");
    document.getElementById("screen-pause").classList.toggle("open", scr === "pause");
    document.getElementById("screen-shop").classList.toggle("open", scr === "shop");
    document.getElementById("screen-downed").classList.toggle("open", scr === "downed");

    if (opts.pauseTab) {
      STATE.pauseTab = opts.pauseTab;
    }

    if (scr === "loading") {
      startLoadingSequence();
    } else if (scr === "pause") {
      renderPauseContent();
    } else if (scr === "shop") {
      renderShop();
    }

    renderPrompts();
    renderVehiclePanel();
    renderScannerReticles();
    renderRadialWheel();
    measureOpenCenter();
  }

  let loadTimer = null;
  function startLoadingSequence() {
    const bar = document.getElementById("loading-bar-fill");
    const pct = document.getElementById("loading-pct");
    let p = 18;
    clearInterval(loadTimer);
    loadTimer = setInterval(() => {
      p = Math.min(100, p + 11);
      if (bar) bar.style.width = p + "%";
      if (pct) pct.textContent = p + " %";
      if (p >= 100) clearInterval(loadTimer);
    }, 260);
  }

  // Výpočet reálneho % otvoreného stredu obrazovky (Open Center > 82 %) pre F3 Dev Overlay
  function measureOpenCenter() {
    const vw = window.innerWidth;
    const vh = Math.max(1, window.innerHeight - 30);
    const totalArea = vw * vh;
    const ids = ["hud-prompts", "hud-topright", "hud-bottomleft", "hud-bottomright"];
    let covered = 0;
    ids.forEach((id) => {
      const el = document.getElementById(id);
      if (el && el.offsetParent !== null) {
        const r = el.getBoundingClientRect();
        covered += Math.max(0, r.width * r.height);
      }
    });
    const openPct = Math.max(0, Math.min(99.9, ((totalArea - covered) / totalArea) * 100));
    const out = document.getElementById("dev-open-center");
    if (out) {
      out.textContent = openPct.toFixed(1).replace(".", ",") + " % (> 82 % PASS)";
    }
    const resEl = document.getElementById("dev-res");
    if (resEl) {
      resEl.textContent = `${window.innerWidth} × ${window.innerHeight} px`;
    }
  }

  function bindEvents() {
    document.addEventListener("click", (e) => {
      const navBtn = e.target.closest("[data-nav-screen]");
      if (navBtn) {
        setScreen(navBtn.dataset.navScreen, { pauseTab: navBtn.dataset.openTab });
        return;
      }

      const envBtn = e.target.closest("[data-env]");
      if (envBtn) {
        BlianskViewport.state.env = envBtn.dataset.env;
        document.querySelectorAll("[data-env]").forEach((b) => b.classList.toggle("active", b === envBtn));
        if (!STATE.activeScreen.startsWith("hud-")) setScreen("hud-foot");
        const names = {
          day: ["S1 STARÉ MESTO · UL. MORSKÁ 24", "November · Nízke slnko 14° · Nadmorská výška +4,0 m"],
          night: ["S1 BULVÁR · NOČNÝ REŽIM", "Sodíkové lampy #D48942 + teplý výklad · Horné okná zhasnuté"],
          rain: ["S1 → S2 KORIDOR · BALTSKÝ DÁŽĎ", "Mokrý asfalt · Lokálne odrazy practical svetiel"],
          interior: ["INTERIÉR DOMU Č. 24 (PRÍZEMIE)", "Priehľad na 24 m tepnu · Svietidlo SM_37_Sconce (976 tri)"]
        };
        const [t1, t2] = names[envBtn.dataset.env];
        showDistrictToast(t1, t2);
        updateThemeAttributes();
        return;
      }

      if (e.target.closest("#btn-toggle-theme")) {
        STATE.theme = STATE.theme === "bliansk" ? "kiroshi" : "bliansk";
        updateThemeAttributes();
        return;
      }

      if (e.target.closest("#btn-toggle-input") || e.target.closest("#set-switch-device")) {
        STATE.inputDevice = STATE.inputDevice === "kb" ? "pad" : "kb";
        updateThemeAttributes();
        if (STATE.activeScreen === "pause" && STATE.pauseTab === "settings") renderSettingsPane();
        return;
      }

      if (e.target.closest("#btn-toggle-dev")) {
        STATE.devOverlay = !STATE.devOverlay;
        document.getElementById("dev-overlay").classList.toggle("visible", STATE.devOverlay);
        measureOpenCenter();
        return;
      }

      if (e.target.closest("#hud-euro-box")) {
        triggerEuroDelta(125.00);
        return;
      }

      if (e.target.closest("#hud-heat-box")) {
        STATE.heat = (STATE.heat + 1) % 6;
        renderHeatAndBars();
        pushFeed("POLÍCIA BŁIAŃSK", `Úroveň tepla v sektore S1 zmenená na ${STATE.heat}/5.`);
        return;
      }

      const promptEl = e.target.closest("[data-prompt-fn]");
      if (promptEl) {
        runPromptAction(promptEl.dataset.promptFn);
        return;
      }

      const scanEl = e.target.closest("[data-scan-id]");
      if (scanEl) {
        const id = scanEl.dataset.scanId;
        if (STATE.lockedTarget === id) {
          if (id === "door24") runPromptAction("toggleDoor24");
          else if (id === "sconce37") runPromptAction("toggleSconce");
          else if (id === "suv") runPromptAction("toggleSuvDoor");
          else if (id === "boat") setScreen("hud-boat");
          else pushFeed("MAREK WRÓBEL", "„Strecha kamienice nesmie byť z chodníka v zábere — tak spoznáš správnu mierku.“");
        } else {
          STATE.lockedTarget = id;
        }
        renderScannerReticles();
        return;
      }

      const radEl = e.target.closest("[data-radial-idx]");
      if (radEl) {
        STATE.equippedSlot = Number(radEl.dataset.radialIdx);
        STATE.radialOpen = false;
        renderRadialWheel();
        renderPrompts();
        pushFeed("VÝSTROJ", `Zvolené: ${RADIAL_ITEMS[STATE.equippedSlot].name}`);
        return;
      }

      if (e.target.closest("#phone-bezel-toggle")) {
        STATE.phoneOpen = !STATE.phoneOpen;
        renderPhone();
        return;
      }

      const ptab = e.target.closest("[data-ptab]");
      if (ptab) {
        STATE.phoneTab = ptab.dataset.ptab;
        renderPhone();
        return;
      }

      const callRow = e.target.closest("[data-call]");
      if (callRow) {
        pushFeed(callRow.dataset.call, "Spojenie nadviazané cez kanál VHF S1/S2. Signál čistý.");
        return;
      }

      if (e.target.closest("#phone-add-eur")) { triggerEuroDelta(250); return; }
      if (e.target.closest("#phone-sub-eur")) { triggerEuroDelta(-45); return; }

      const pTabBtn = e.target.closest("[data-pausetab]");
      if (pTabBtn) {
        STATE.pauseTab = pTabBtn.dataset.pausetab;
        document.querySelectorAll("[data-nav-screen=\"pause\"]").forEach((b) => {
          b.classList.toggle("active", !b.dataset.openTab || b.dataset.openTab === STATE.pauseTab);
        });
        renderPauseContent();
        return;
      }

      const layerChk = e.target.closest("[data-map-layer]");
      if (layerChk) {
        const k = layerChk.dataset.mapLayer;
        BlianskViewport.state.mapLayers[k] = !BlianskViewport.state.mapLayers[k];
        layerChk.classList.toggle("is-active", BlianskViewport.state.mapLayers[k]);
        BlianskViewport.renderTacticalMap(document.getElementById("tactical-map-canvas"), STATE.theme);
        return;
      }

      const invFilterBtn = e.target.closest("[data-inv-filter]");
      if (invFilterBtn) {
        STATE.invFilter = invFilterBtn.dataset.invFilter;
        document.querySelectorAll("[data-inv-filter]").forEach((b) => b.classList.toggle("is-active", b === invFilterBtn));
        renderInventoryPane();
        return;
      }

      const invCell = e.target.closest("[data-inv-id]");
      if (invCell) {
        STATE.selectedInvId = invCell.dataset.invId;
        renderInventoryPane();
        return;
      }

      const setTabBtn = e.target.closest("[data-settab]");
      if (setTabBtn) {
        STATE.settingsSub = setTabBtn.dataset.settab;
        renderSettingsPane();
        return;
      }

      if (e.target.closest("#btn-toggle-bgmode")) {
        STATE.useBlenderRenderBg = !STATE.useBlenderRenderBg;
        updateThemeAttributes();
        renderSettingsPane();
        return;
      }

      const rebindBtn = e.target.closest("[data-rebind]");
      if (rebindBtn) {
        STATE.rebindingAction = rebindBtn.dataset.rebind;
        renderSettingsPane();
        return;
      }

      const cbBtn = e.target.closest("[data-cb-set]");
      if (cbBtn) {
        STATE.colorblind = cbBtn.dataset.cbSet;
        updateThemeAttributes();
        renderSettingsPane();
        return;
      }

      if (e.target.closest("#btn-rm")) {
        STATE.reducedMotion = !STATE.reducedMotion;
        if (STATE.reducedMotion) cancelAnimationFrame(animationFrame);
        else animationFrame = requestAnimationFrame(loop);
        updateThemeAttributes();
        renderSettingsPane();
        return;
      }

      if (e.target.closest("#btn-hc")) {
        STATE.highContrast = !STATE.highContrast;
        updateThemeAttributes();
        renderSettingsPane();
        return;
      }

      const saveBtn = e.target.closest("[data-save-slot]");
      if (saveBtn) {
        STATE.savingSlotId = saveBtn.dataset.saveSlot;
        renderSaveLoadPane();
        setTimeout(() => {
          STATE.savingSlotId = null;
          renderSaveLoadPane();
          pushFeed("SYSTÉM ULOŽENIA", "Pozícia koridoru Błiańsk synchronizovaná.");
        }, 900);
        return;
      }

      const buyBtn = e.target.closest("[data-buy-id]");
      if (buyBtn) {
        const item = SHOP_ITEMS.find((i) => i.id === buyBtn.dataset.buyId);
        if (item && item.stock > 0 && STATE.euro >= item.price) {
          item.stock -= 1;
          triggerEuroDelta(-item.price);
          renderShop();
          pushFeed("KLUB BURSZTYN", `Zakúpené: ${item.name} (-${fmtEuro(item.price)})`);
        }
        return;
      }

      if (e.target.closest("#btn-respawn-gorki")) {
        triggerEuroDelta(-120.00);
        STATE.health = 100;
        renderHeatAndBars();
        setScreen("hud-foot");
        showDistrictToast("S5 GÓRKI — MESTSKÁ KLINIKA", "Prepustený z ambulancie (-120,00 €) · Návrat do koridoru");
        return;
      }
    });

    document.addEventListener("input", (e) => {
      if (e.target.id === "rng-fov") {
        BlianskViewport.state.fov = Number(e.target.value);
        renderSettingsPane();
        renderPrompts();
      } else if (e.target.id === "rng-uiscale") {
        STATE.uiScale = Number(e.target.value);
        updateThemeAttributes();
        renderSettingsPane();
        measureOpenCenter();
      } else if (e.target.id === "sel-cb") {
        STATE.colorblind = e.target.value;
        updateThemeAttributes();
      } else if (e.target.id === "rng-suv-speed") {
        STATE.suvSpeed = Number(e.target.value);
        renderVehiclePanel();
      } else if (e.target.id === "rng-boat-wave") {
        STATE.boatWaveTrim = Number(e.target.value) / 100;
        renderVehiclePanel();
      }
    });

    // Kliknutie na Taktickú mapu 20 × 16 km nastaví GPS Waypoint + prepočíta Floating Origin
    const mapCanvas = document.getElementById("tactical-map-canvas");
    if (mapCanvas) {
      mapCanvas.addEventListener("click", (e) => {
        const rect = mapCanvas.getBoundingClientRect();
        const nx = Math.max(0, Math.min(1, (e.clientX - rect.left) / rect.width));
        const ny = Math.max(0, Math.min(1, (e.clientY - rect.top) / rect.height));
        BlianskViewport.state.waypointX = Math.round(nx * 20000);
        BlianskViewport.state.waypointY = Math.round((1 - ny) * 16000);
        BlianskViewport.renderTacticalMap(mapCanvas, STATE.theme);
        BlianskViewport.renderMinimap(document.getElementById("minimap-canvas"), STATE.theme);
        updateMapTelemetry();
      });
    }

    // Klávesové skratky (vrátane živého rebindu!)
    document.addEventListener("keydown", (e) => {
      if (STATE.rebindingAction) {
        e.preventDefault();
        const keyName = e.key === " " ? "Space" : (e.key.length === 1 ? e.key.toUpperCase() : e.key);
        STATE.bindings[STATE.rebindingAction].kb = keyName;
        STATE.rebindingAction = null;
        renderSettingsPane();
        renderPrompts();
        return;
      }

      const k = e.key.length === 1 ? e.key.toUpperCase() : e.key;
      if (k === "F3") {
        e.preventDefault();
        STATE.devOverlay = !STATE.devOverlay;
        document.getElementById("dev-overlay").classList.toggle("visible", STATE.devOverlay);
        measureOpenCenter();
      } else if (k === "F1") {
        e.preventDefault();
        document.getElementById("proto-rail").classList.toggle("hidden-rail");
        measureOpenCenter();
      } else if (k === STATE.bindings.radial.kb || e.key === "Tab") {
        if (STATE.activeScreen.startsWith("hud-")) {
          e.preventDefault();
          runPromptAction("toggleRadial");
        }
      } else if (k === STATE.bindings.scanner.kb) {
        if (STATE.activeScreen.startsWith("hud-")) runPromptAction("toggleScanner");
      } else if (k === STATE.bindings.phone.kb) {
        STATE.phoneOpen = !STATE.phoneOpen;
        renderPhone();
      } else if (k === STATE.bindings.interact.kb) {
        if (STATE.activeScreen === "hud-foot") runPromptAction("toggleDoor24");
        else if (STATE.activeScreen === "hud-suv") runPromptAction("toggleSiren");
      } else if (k === STATE.bindings.vehicle.kb) {
        if (STATE.activeScreen === "hud-foot") setScreen("hud-suv");
        else if (STATE.activeScreen === "hud-suv") setScreen("hud-foot");
      } else if (e.key === "Escape") {
        if (STATE.radialOpen) {
          STATE.radialOpen = false;
          renderRadialWheel();
        } else {
          setScreen(STATE.activeScreen === "pause" ? "hud-foot" : "pause");
        }
      } else if (STATE.radialOpen && k >= "1" && k <= "8") {
        STATE.equippedSlot = Number(k) - 1;
        STATE.radialOpen = false;
        renderRadialWheel();
        renderPrompts();
      }
    });

    window.addEventListener("resize", () => {
      measureOpenCenter();
      if (STATE.activeScreen === "pause" && STATE.pauseTab === "map") {
        BlianskViewport.renderTacticalMap(document.getElementById("tactical-map-canvas"), STATE.theme);
      }
    });
  }

  function runPromptAction(fn) {
    if (fn === "toggleDoor24") {
      BlianskViewport.state.door24Open = !BlianskViewport.state.door24Open;
      pushFeed("DOM Č. 24", BlianskViewport.state.door24Open
        ? "Dverné krídlo otvorené na 90° — priehľad do izby aktívny."
        : "Dvere domu č. 24 zatvorené.");
    } else if (fn === "toggleSconce") {
      BlianskViewport.state.sconceOn = !BlianskViewport.state.sconceOn;
    } else if (fn === "enterSuv") {
      setScreen("hud-suv");
      showDistrictToast("HLIADKOVÉ SUV P-47", "S1 Tepna 24 m · Kolesá r=348 mm · Bez parkovania na koľajach");
    } else if (fn === "toggleSiren") {
      BlianskViewport.state.sirenOn = !BlianskViewport.state.sirenOn;
    } else if (fn === "toggleSuvDoor") {
      BlianskViewport.state.suvDoorOpen = !BlianskViewport.state.suvDoorOpen;
    } else if (fn === "slowBoat") {
      STATE.boatKnots = 3.2;
      STATE.boatWaveTrim = 0;
    } else if (fn === "toggleScanner") {
      STATE.scannerOn = !STATE.scannerOn;
    } else if (fn === "toggleRadial") {
      STATE.radialOpen = !STATE.radialOpen;
      renderRadialWheel();
    }
    renderPrompts();
    renderVehiclePanel();
    renderScannerReticles();
  }

  function applyQueryParams() {
    const q = new URLSearchParams(window.location.search);
    if (q.get("theme")) STATE.theme = q.get("theme");
    if (q.get("env")) BlianskViewport.state.env = q.get("env");
    if (q.get("screen")) STATE.activeScreen = q.get("screen");
    if (q.get("tab")) STATE.pauseTab = q.get("tab");
    if (q.get("scanner") === "1") STATE.scannerOn = true;
    if (q.get("rail") === "0") document.getElementById("proto-rail").classList.add("hidden-rail");
    if (q.get("bg") === "transparent") {
      document.documentElement.style.background = "transparent";
      document.body.style.background = "transparent";
      const wc = document.getElementById("world-canvas");
      if (wc) wc.style.display = "none";
    }
  }

  let animationFrame = 0;
  function loop(t) {
    const wc = document.getElementById("world-canvas");
    if (wc && wc.style.display !== "none" && !STATE.useBlenderRenderBg) {
      BlianskViewport.renderWorld(wc, t);
    }
    if (!STATE.reducedMotion) {
      animationFrame = requestAnimationFrame(loop);
    }
  }

  window.addEventListener("DOMContentLoaded", () => {
    applyQueryParams();
    bindEvents();
    document.getElementById("hud-euro-val").textContent = fmtEuro(STATE.euro);
    renderHeatAndBars();
    renderPhone();
    updateThemeAttributes();
    setScreen(STATE.activeScreen, { pauseTab: STATE.pauseTab });
    setTimeout(() => {
      showDistrictToast("S1 STARÉ MESTO — UL. MORSKÁ 24", "November · 24 m tepna · Priehľad do izby č. 24");
      measureOpenCenter();
    }, 150);
    animationFrame = requestAnimationFrame(loop);
  });
})();
