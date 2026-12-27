/* ==========================================================================
   PROJEKT-47 // BŁIAŃSK — ŽIVÝ CANVAS VIEWPORT & MINIMAPA & TAKTICKÁ MAPA 20×16 km
   Režimy: Deň (november) · Noc (sodík + teplý výklad) · Dážď (mokrý asfalt) · Interiér č. 24
   Dodržiava zamknutú paletu (#6B443C, #D9C6A6, #D48942, #3F3834) a 3. osobu FOV 60°
   (strecha 5-poschodového domu je pri pohľade z chodníka prísne mimo horného okraja záberu!).
   ========================================================================== */

(function () {
  const PAL = {
    brick: "#6B443C",
    brickDark: "#4E332E",
    plaster: "#D9C6A6",
    plasterG: "#C3C9AD",
    roof: "#3F3834",
    redOld: "#8A3A32",
    sodium: "#D48942",
    steel: "#6F94AD",
    panelBeige: "#C6B9A3",
    panelBlue: "#57748B",
    sea: "#3B4D50"
  };

  // Dážď kvapky
  const rainDrops = Array.from({ length: 150 }, (_, i) => ({
    x: (i * 73) % 1000 / 1000,
    y: (i * 137) % 1000 / 1000,
    len: 14 + (i % 5) * 5,
    spd: 0.018 + (i % 4) * 0.004
  }));

  function drawBrickTexture(ctx, x, y, w, h, baseColor, mortarColor, rows) {
    ctx.fillStyle = baseColor;
    ctx.fillRect(x, y, w, h);
    ctx.strokeStyle = mortarColor;
    ctx.lineWidth = 1;
    const rh = h / rows;
    for (let r = 1; r < rows; r++) {
      const yy = y + r * rh;
      ctx.beginPath();
      ctx.moveTo(x, yy);
      ctx.lineTo(x + w, yy);
      ctx.stroke();
    }
  }

  window.BlianskViewport = {
    state: {
      env: "night",       // 'day' | 'night' | 'rain' | 'interior'
      fov: 60,
      vehMode: "foot",    // 'foot' | 'suv' | 'boat'
      sirenOn: false,
      suvDoorOpen: true,
      door24Open: true,
      sconceOn: true,
      playerWorldX: 12365,
      playerWorldY: 5218,
      waypointX: 12890,
      waypointY: 5410,
      mapLayers: {
        transit: true,
        interiors: true,
        patrols: true,
        maritime: true
      }
    },

    renderWorld(canvas, t) {
      if (!canvas) return;
      const dpr = Math.min(window.devicePixelRatio || 1, 2);
      const W = canvas.clientWidth || window.innerWidth;
      const H = canvas.clientHeight || window.innerHeight;
      if (canvas.width !== Math.floor(W * dpr) || canvas.height !== Math.floor(H * dpr)) {
        canvas.width = Math.floor(W * dpr);
        canvas.height = Math.floor(H * dpr);
      }
      const ctx = canvas.getContext("2d");
      ctx.save();
      ctx.scale(dpr, dpr);

      const st = this.state;
      const fovScale = 60 / Math.max(45, Math.min(95, st.fov));

      if (st.env === "interior") {
        this.drawInterior24(ctx, W, H, t, fovScale);
        ctx.restore();
        return;
      }

      const isNight = st.env === "night" || st.env === "rain";
      const isRain = st.env === "rain";

      // Horizont z úrovne chodníka (3. osoba, vodorovný pohľad)
      const hz = H * 0.50;
      const vpX = W * 0.52;

      // 1. Novembrová baltská obloha + hmla na konci bulváru (cp77_145 / gtavi_030)
      const skyGrad = ctx.createLinearGradient(0, 0, 0, hz + H * 0.1);
      if (isNight) {
        skyGrad.addColorStop(0, "#0b0f16");
        skyGrad.addColorStop(0.65, "#171e27");
        skyGrad.addColorStop(1, "#2a2723");
      } else {
        skyGrad.addColorStop(0, "#6e7d88");
        skyGrad.addColorStop(0.6, "#9aa5ab");
        skyGrad.addColorStop(1, "#c4c2ba");
      }
      ctx.fillStyle = skyGrad;
      ctx.fillRect(0, 0, W, hz + 20);

      // Nízke novembrové slnko za oparom (len cez deň)
      if (!isNight) {
        const sunGrad = ctx.createRadialGradient(vpX + W * 0.08, hz - H * 0.14, 4, vpX + W * 0.08, hz - H * 0.14, W * 0.24);
        sunGrad.addColorStop(0, "rgba(244, 222, 186, 0.72)");
        sunGrad.addColorStop(0.35, "rgba(220, 198, 168, 0.24)");
        sunGrad.addColorStop(1, "rgba(196, 194, 186, 0)");
        ctx.fillStyle = sunGrad;
        ctx.fillRect(0, 0, W, hz + 20);
      }

      // 2. Vzdialené bloky S4 (11-podlažný béžový panelák v hmle) a S2 prístavný žeriav na konci bulváru
      const fogAlpha = isNight ? 0.58 : 0.68;
      ctx.fillStyle = isNight ? "#1c222a" : "#8b9499";
      // S4 Panelák silueta v diaľke
      ctx.fillRect(vpX - W * 0.085, hz - H * 0.23, W * 0.055, H * 0.23);
      // Modré balkónové pásy paneláku
      ctx.fillStyle = isNight ? "rgba(87,116,139,0.28)" : "rgba(87,116,139,0.45)";
      for (let f = 0; f < 9; f++) {
        ctx.fillRect(vpX - W * 0.08, hz - H * 0.21 + f * (H * 0.022), W * 0.044, 2);
      }
      // S2 Prístavný žeriav v opare (cp77_038)
      ctx.strokeStyle = isNight ? "rgba(111,148,173,0.25)" : "rgba(75,88,96,0.42)";
      ctx.lineWidth = 2;
      ctx.beginPath();
      ctx.moveTo(vpX + W * 0.03, hz);
      ctx.lineTo(vpX + W * 0.042, hz - H * 0.20);
      ctx.lineTo(vpX + W * 0.11, hz - H * 0.24);
      ctx.moveTo(vpX + W * 0.042, hz - H * 0.16);
      ctx.lineTo(vpX - W * 0.005, hz - H * 0.18);
      ctx.stroke();

      // 3. Vozovka 24 m tepny (asfalt + električkový pás 6,5 m v strede + obrubníky 14 cm)
      const asphGrad = ctx.createLinearGradient(0, hz, 0, H);
      if (isNight) {
        asphGrad.addColorStop(0, "#171a1f");
        asphGrad.addColorStop(0.5, isRain ? "#101419" : "#181b20");
        asphGrad.addColorStop(1, isRain ? "#0c0f13" : "#14171b");
      } else {
        asphGrad.addColorStop(0, "#565a5e");
        asphGrad.addColorStop(1, "#35383c");
      }
      ctx.fillStyle = asphGrad;
      ctx.fillRect(0, hz, W, H - hz);

      // Ľavý chodník 2,5 m (pred domom č. 24)
      ctx.fillStyle = isNight ? "#252629" : "#6f706e";
      ctx.beginPath();
      ctx.moveTo(0, hz);
      ctx.lineTo(vpX - W * 0.04, hz);
      ctx.lineTo(W * 0.28, H);
      ctx.lineTo(0, H);
      ctx.closePath();
      ctx.fill();

      // Žulový obrubník 14 cm
      ctx.fillStyle = isNight ? "#38393c" : "#8b8a85";
      ctx.beginPath();
      ctx.moveTo(vpX - W * 0.04, hz);
      ctx.lineTo(vpX - W * 0.036, hz);
      ctx.lineTo(W * 0.305, H);
      ctx.lineTo(W * 0.28, H);
      ctx.closePath();
      ctx.fill();

      // Pravý chodník + kanál/nábrežie
      ctx.fillStyle = isNight ? "#202327" : "#666968";
      ctx.beginPath();
      ctx.moveTo(vpX + W * 0.05, hz);
      ctx.lineTo(W, hz);
      ctx.lineTo(W, H);
      ctx.lineTo(W * 0.86, H);
      ctx.closePath();
      ctx.fill();

      // Koľaje električky v strede 24 m tepny (6,5 m pás)
      ctx.strokeStyle = isNight ? "rgba(155, 168, 180, 0.38)" : "rgba(200, 205, 210, 0.55)";
      ctx.lineWidth = 1.6;
      [-0.08, -0.04, 0.05, 0.09].forEach((off) => {
        ctx.beginPath();
        ctx.moveTo(vpX + off * W * 0.05, hz);
        ctx.lineTo(vpX + off * W * 1.45, H);
        ctx.stroke();
      });

      // 4. ĽAVÁ STRANA BULVÁRU: 5-poschodová tehlová kamienica & DOM Č. 24
      // DÔLEŽITÉ PRAVIDLO MIERKY (gtav_081): Strecha 5-poschodového domu (16,6 m+) presahuje HORNÝ okraj záberu (y < -80)!
      const bLeftEnd = vpX - W * 0.04;
      ctx.save();
      ctx.beginPath();
      ctx.moveTo(0, -H * 0.45 * fovScale); // strecha mimo záberu!
      ctx.lineTo(bLeftEnd, hz - H * 0.27 * fovScale);
      ctx.lineTo(bLeftEnd, hz);
      ctx.lineTo(W * 0.19, H * 0.88);
      ctx.lineTo(0, H * 0.96);
      ctx.closePath();
      ctx.clip();

      // Hlavné tehlové murivo #6B443C
      drawBrickTexture(
        ctx,
        0,
        -40,
        bLeftEnd,
        H,
        isNight ? "#3c2622" : PAL.brick,
        isNight ? "rgba(20,14,13,0.45)" : "rgba(190,174,154,0.22)",
        56
      );

      // Kamenný sokel a kordónová rímsa nad 4,2 m obchodným prízemím
      ctx.fillStyle = isNight ? "#2b2523" : PAL.roof;
      ctx.beginPath();
      ctx.moveTo(0, H * 0.56);
      ctx.lineTo(bLeftEnd, hz - H * 0.045);
      ctx.lineTo(bLeftEnd, hz - H * 0.038);
      ctx.lineTo(0, H * 0.585);
      ctx.closePath();
      ctx.fill();

      // Susedný omietkový blok #D9C6A6 ďalej v ulici
      ctx.fillStyle = isNight ? "#5d5446" : PAL.plaster;
      ctx.fillRect(W * 0.27, -20, bLeftEnd - W * 0.27, H);

      // Horné okná — v noci väčšina tmavá (gtav_099)!
      for (let col = 0; col < 6; col++) {
        const tCol = col / 6;
        const wx = W * (0.035 + tCol * 0.37);
        const ww = Math.max(8, W * 0.032 * (1 - tCol * 0.68));
        for (let fl = 1; fl <= 4; fl++) {
          const wy = H * (0.50 - fl * 0.135 * (1 - tCol * 0.55));
          const wh = Math.max(12, H * 0.085 * (1 - tCol * 0.62));
          const litWindow = isNight && col === 2 && fl === 2;
          ctx.fillStyle = "#1a1817";
          ctx.fillRect(wx - 2, wy - 2, ww + 4, wh + 4);
          ctx.fillStyle = litWindow
            ? "rgba(226, 173, 104, 0.72)"
            : isNight
            ? "#13171d"
            : "#33424c";
          ctx.fillRect(wx, wy, ww, wh);
          // Parapet
          ctx.fillStyle = isNight ? "#48423b" : PAL.plaster;
          ctx.fillRect(wx - 3, wy + wh, ww + 6, 3);
        }
      }
      ctx.restore();

      // 5. DOM Č. 24: Otvorené dvere 2,1 × 0,9 m + teplý výklad v jednej expozícii s ulicou (cp77_007 + gtavi_084)
      const d24X = W * 0.075;
      const d24Y = H * 0.61;
      const d24W = W * 0.052;
      const d24H = H * 0.255;

      // Tabuľka s číslom domu "24" (baltská modrobiela smaltovaná tabuľka)
      ctx.fillStyle = "#1f3547";
      ctx.fillRect(d24X + d24W + 8, d24Y + 6, 24, 18);
      ctx.strokeStyle = "#d9c6a6";
      ctx.lineWidth = 1;
      ctx.strokeRect(d24X + d24W + 8, d24Y + 6, 24, 18);
      ctx.fillStyle = "#ece5d8";
      ctx.font = "bold 11px monospace";
      ctx.fillText("24", d24X + d24W + 13, d24Y + 19);

      // Rám dverí 2,1 × 0,9 m
      ctx.fillStyle = "#241917";
      ctx.fillRect(d24X - 4, d24Y - 4, d24W + 8, d24H + 4);

      if (st.door24Open) {
        // Pohľad z chodníka priamo do osvetlenej izby domu č. 24!
        const roomGrad = ctx.createLinearGradient(d24X, d24Y, d24X + d24W, d24Y + d24H);
        roomGrad.addColorStop(0, st.sconceOn ? "#d9a25f" : "#4b463f");
        roomGrad.addColorStop(0.65, st.sconceOn ? "#8d5e34" : "#2c2926");
        roomGrad.addColorStop(1, "#38281d");
        ctx.fillStyle = roomGrad;
        ctx.fillRect(d24X, d24Y, d24W, d24H);

        // Vnútorný stôl + nástenné svietidlo SM_37_Sconce na stene mimo dráhy dverí
        if (st.sconceOn) {
          ctx.fillStyle = "#fff1cf";
          ctx.fillRect(d24X + d24W * 0.68, d24Y + d24H * 0.28, 7, 11);
          const sconceGlow = ctx.createRadialGradient(
            d24X + d24W * 0.72, d24Y + d24H * 0.32, 2,
            d24X + d24W * 0.72, d24Y + d24H * 0.32, d24W * 0.75
          );
          sconceGlow.addColorStop(0, "rgba(255, 224, 160, 0.75)");
          sconceGlow.addColorStop(1, "rgba(212, 137, 66, 0)");
          ctx.fillStyle = sconceGlow;
          ctx.fillRect(d24X, d24Y, d24W, d24H);
        }
        // Stôl v izbe
        ctx.fillStyle = "#3a251a";
        ctx.fillRect(d24X + d24W * 0.16, d24Y + d24H * 0.66, d24W * 0.54, 5);
        ctx.fillRect(d24X + d24W * 0.22, d24Y + d24H * 0.66, 4, d24H * 0.32);

        // Dverné krídlo otvorené na 90° dovnútra
        ctx.fillStyle = "#4d2f28";
        ctx.beginPath();
        ctx.moveTo(d24X, d24Y);
        ctx.lineTo(d24X + d24W * 0.22, d24Y + 8);
        ctx.lineTo(d24X + d24W * 0.22, d24Y + d24H - 6);
        ctx.lineTo(d24X, d24Y + d24H);
        ctx.closePath();
        ctx.fill();
      } else {
        ctx.fillStyle = PAL.redOld;
        ctx.fillRect(d24X, d24Y, d24W, d24H);
      }

      // Teplý výklad vedľa dverí č. 24 (gtavi_084)
      const winX = W * 0.155;
      const winY = H * 0.60;
      const winW = W * 0.085;
      const winH = H * 0.17;
      ctx.fillStyle = "#221b18";
      ctx.fillRect(winX - 3, winY - 3, winW + 6, winH + 6);
      ctx.fillStyle = isNight ? "rgba(225, 162, 86, 0.78)" : "rgba(155, 168, 166, 0.62)";
      ctx.fillRect(winX, winY, winW, winH);
      // Vnútorné police vo výklade čitateľné v jednej expozícii
      ctx.fillStyle = "rgba(42, 28, 22, 0.62)";
      ctx.fillRect(winX + 6, winY + winH * 0.52, winW - 12, 3);
      ctx.fillRect(winX + 12, winY + winH * 0.76, winW - 24, 3);

      // 6. PRAVÁ STRANA ULICE: Tehlový prístavný sklad + Baltské borovice (alpha silueta, nie gule!)
      const rStart = vpX + W * 0.06;
      ctx.fillStyle = isNight ? "#2e201d" : PAL.brickDark;
      ctx.beginPath();
      ctx.moveTo(rStart, hz - H * 0.14);
      ctx.lineTo(W * 0.85, -H * 0.12);
      ctx.lineTo(W * 0.85, H * 0.64);
      ctx.lineTo(rStart, hz + 6);
      ctx.closePath();
      ctx.fill();

      // Baltské borovice pri nábreží (vrstvené rozoklané koruny ihličia)
      [0.64, 0.74].forEach((px, idx) => {
        const bx = W * px;
        const by = hz + (idx * 26);
        ctx.fillStyle = isNight ? "#2a1f1a" : "#563b2d";
        ctx.fillRect(bx - 3, by - 78, 6, 82);
        ctx.fillStyle = isNight ? "#16241f" : "#2d4338";
        for (let tier = 0; tier < 4; tier++) {
          const ty = by - 88 + tier * 14;
          const tw = 26 + tier * 9;
          ctx.beginPath();
          ctx.moveTo(bx, ty - 14);
          ctx.lineTo(bx + tw, ty + 5);
          ctx.lineTo(bx - tw, ty + 5);
          ctx.closePath();
          ctx.fill();
        }
      });

      // 7. SODÍKOVÉ POULIČNÉ LAMPY (#D48942) + TROLEJOVÉ STĹPY
      const lamps = [
        { x: W * 0.255, y: H * 0.84, h: H * 0.56, arm: 46 },
        { x: W * 0.375, y: H * 0.66, h: H * 0.34, arm: 28 },
        { x: W * 0.445, y: H * 0.56, h: H * 0.20, arm: 16 },
        { x: W * 0.785, y: H * 0.76, h: H * 0.45, arm: -36 }
      ];
      lamps.forEach((L) => {
        ctx.strokeStyle = isNight ? "#2e343b" : "#4b5258";
        ctx.lineWidth = Math.max(2, Math.abs(L.arm) * 0.09);
        ctx.beginPath();
        ctx.moveTo(L.x, L.y);
        ctx.lineTo(L.x, L.y - L.h);
        ctx.lineTo(L.x + L.arm, L.y - L.h - 6);
        ctx.stroke();

        // Emisívne teleso sodíkovej lampy
        const lx = L.x + L.arm;
        const ly = L.y - L.h - 6;
        ctx.fillStyle = isNight ? "#ffd28a" : "#cfd5da";
        ctx.fillRect(lx - 5, ly - 2, 10, 4);

        if (isNight) {
          const g = ctx.createRadialGradient(lx, ly, 2, lx, ly, Math.abs(L.arm) * 3.2);
          g.addColorStop(0, "rgba(255, 194, 102, 0.55)");
          g.addColorStop(0.4, "rgba(212, 137, 66, 0.20)");
          g.addColorStop(1, "rgba(212, 137, 66, 0)");
          ctx.fillStyle = g;
          ctx.beginPath();
          ctx.arc(lx, ly, Math.abs(L.arm) * 3.2, 0, Math.PI * 2);
          ctx.fill();
        }
      });

      // 8. MOKRÝ ASFALT — LOKÁLNE KALUŽE A ZRKADLENIE PRACTICAL SVETLA (gtavi_032)
      if (isNight || isRain) {
        const refls = [
          { x: W * 0.29, y: H * 0.80, w: 32, h: 120, c: "rgba(212, 137, 66, 0.30)" },
          { x: W * 0.19, y: H * 0.86, w: 54, h: 85, c: "rgba(225, 162, 86, 0.24)" },
          { x: W * 0.40, y: H * 0.67, w: 20, h: 70, c: "rgba(212, 137, 66, 0.22)" },
          { x: W * 0.74, y: H * 0.78, w: 28, h: 95, c: "rgba(212, 137, 66, 0.22)" }
        ];
        refls.forEach((r) => {
          const rg = ctx.createLinearGradient(r.x, r.y, r.x, r.y + r.h);
          rg.addColorStop(0, r.c);
          rg.addColorStop(1, "rgba(212, 137, 66, 0)");
          ctx.fillStyle = rg;
          ctx.fillRect(r.x - r.w / 2, r.y, r.w, r.h);
        });
      }

      // 9. POLICAJNÉ SUV PRI OBRUBNÍKU (kolesá r=348 mm presne na asfalte, pootvorené dvere nad 14 cm obrubníkom — gtav_093)
      const suvX = W * 0.345;
      const suvY = H * 0.745;
      const suvW = 134;
      const suvH = 58;
      // Tieň pod kolesami (žiadne vznášanie!)
      ctx.fillStyle = "rgba(0,0,0,0.58)";
      ctx.fillRect(suvX - 6, suvY + suvH - 5, suvW + 12, 9);

      // Karoséria SUV (baltská polnočná modrá + strieborný hliadkový pás POLÍCIA)
      ctx.fillStyle = isNight ? "#1c2633" : "#28374a";
      ctx.beginPath();
      ctx.moveTo(suvX, suvY + 24);
      ctx.lineTo(suvX + 18, suvY + 4);
      ctx.lineTo(suvX + suvW - 22, suvY + 4);
      ctx.lineTo(suvX + suvW, suvY + 22);
      ctx.lineTo(suvX + suvW, suvY + suvH - 10);
      ctx.lineTo(suvX, suvY + suvH - 10);
      ctx.closePath();
      ctx.fill();
      ctx.strokeStyle = "#6f94ad";
      ctx.lineWidth = 1.2;
      ctx.stroke();

      // Reflexný pás
      ctx.fillStyle = "#c9d4de";
      ctx.fillRect(suvX + 4, suvY + 29, suvW - 8, 6);
      // Čelné sklo
      ctx.fillStyle = isNight ? "#111a24" : "#4b6275";
      ctx.fillRect(suvX + 22, suvY + 8, suvW - 46, 16);

      // Otvorené ľavé dvere s vôľou nad obrubníkom
      if (st.suvDoorOpen) {
        ctx.fillStyle = isNight ? "#223041" : "#31445c";
        ctx.beginPath();
        ctx.moveTo(suvX + 4, suvY + 22);
        ctx.lineTo(suvX - 28, suvY + 28);
        ctx.lineTo(suvX - 28, suvY + suvH - 13); // +14 cm nad obrubníkom!
        ctx.lineTo(suvX + 4, suvY + suvH - 11);
        ctx.closePath();
        ctx.fill();
        ctx.strokeStyle = "#d48942";
        ctx.lineWidth = 1;
        ctx.stroke();
      }

      // Kolesá r=348 mm presne v kontakte s asfaltom
      [suvX + 24, suvX + suvW - 24].forEach((wx) => {
        ctx.fillStyle = "#0f1114";
        ctx.beginPath();
        ctx.arc(wx, suvY + suvH - 10, 12, 0, Math.PI * 2);
        ctx.fill();
        ctx.fillStyle = "#7a8694";
        ctx.beginPath();
        ctx.arc(wx, suvY + suvH - 10, 6, 0, Math.PI * 2);
        ctx.fill();
      });

      // Svetelná rampa na streche SUV
      const flashPhase = Math.floor(t / 180) % 2 === 0;
      ctx.fillStyle = st.sirenOn ? (flashPhase ? "#ff2a55" : "#2979ff") : "#364659";
      ctx.fillRect(suvX + 44, suvY - 2, 22, 5);
      ctx.fillStyle = st.sirenOn ? (!flashPhase ? "#ff2a55" : "#2979ff") : "#4f252c";
      ctx.fillRect(suvX + 66, suvY - 2, 22, 5);

      if (st.sirenOn) {
        const sg = ctx.createRadialGradient(suvX + 66, suvY, 4, suvX + 66, suvY, 170);
        sg.addColorStop(0, flashPhase ? "rgba(255,42,85,0.34)" : "rgba(0,180,255,0.34)");
        sg.addColorStop(1, "rgba(0,0,0,0)");
        ctx.fillStyle = sg;
        ctx.fillRect(suvX - 140, suvY - 140, 420, 320);
      }

      // 10. KONTROLNÁ POSTAVA DOSPELÉHO 1,75 m NA CHODNÍKU (kontakt oboch chodidiel so zemou!)
      const pedX = W * 0.22;
      const pedFootY = H * 0.855;
      const pedH = 84;
      // Tieň pod topánkami
      ctx.fillStyle = "rgba(0,0,0,0.5)";
      ctx.fillRect(pedX - 10, pedFootY - 2, 20, 4);
      // Nohy + kabát
      ctx.fillStyle = "#1b1f26";
      ctx.fillRect(pedX - 7, pedFootY - 34, 5, 34);
      ctx.fillRect(pedX + 2, pedFootY - 34, 5, 34);
      ctx.fillStyle = isNight ? "#2b333d" : "#3a4552";
      ctx.fillRect(pedX - 10, pedFootY - 70, 20, 38);
      // Hlava
      ctx.fillStyle = isNight ? "#8f7564" : "#c8a48e";
      ctx.beginPath();
      ctx.arc(pedX, pedFootY - pedH + 7, 7, 0, Math.PI * 2);
      ctx.fill();

      // 11. HMLA POHLCUJÚCA KONIEC BULVÁRU (cp77_145)
      const mist = ctx.createRadialGradient(vpX, hz - 6, 10, vpX, hz - 6, W * 0.34);
      mist.addColorStop(0, isNight ? `rgba(38, 43, 49, ${fogAlpha})` : `rgba(188, 192, 190, ${fogAlpha})`);
      mist.addColorStop(1, "rgba(0,0,0,0)");
      ctx.fillStyle = mist;
      ctx.fillRect(0, hz - H * 0.32, W, H * 0.45);

      // 12. DÁŽĎ
      if (isRain) {
        ctx.strokeStyle = "rgba(195, 214, 228, 0.32)";
        ctx.lineWidth = 1;
        rainDrops.forEach((d) => {
          const ry = ((d.y + (t * 0.0011 * d.spd * 60)) % 1) * H;
          const rx = ((d.x + (ry / H) * 0.08) % 1) * W;
          ctx.beginPath();
          ctx.moveTo(rx, ry);
          ctx.lineTo(rx - 4, ry + d.len);
          ctx.stroke();
        });
      }

      ctx.restore();
    },

    drawInterior24(ctx, W, H, t, fovScale) {
      // Interiér domu č. 24: teplá omietka #D9C6A6, drevená podlaha, SM_37_Sconce vedľa otvorených dverí 2,1×0,9 m s výhľadom na mokrú ulicu!
      ctx.fillStyle = this.state.sconceOn ? "#5c4b3c" : "#24211e";
      ctx.fillRect(0, 0, W, H);

      // Strop a podlaha
      ctx.fillStyle = this.state.sconceOn ? "#47392e" : "#1b1816";
      ctx.fillRect(0, 0, W, H * 0.16);
      ctx.fillStyle = this.state.sconceOn ? "#3a271e" : "#171210";
      ctx.fillRect(0, H * 0.76, W, H * 0.24);

      // Otvorené dvere 2,1 × 0,9 m a okno von na novembrovú ulicu Błiańska (jedna expozícia!)
      const outX = W * 0.34, outY = H * 0.22, outW = W * 0.16, outH = H * 0.54;
      ctx.fillStyle = "#161d26";
      ctx.fillRect(outX, outY, outW, outH);
      // Vonkajšia sodíková lampa a tehlová kamienica oproti cez 24 m tepnu
      ctx.fillStyle = "#4c302a";
      ctx.fillRect(outX + 6, outY + 12, outW - 12, outH * 0.55);
      ctx.fillStyle = "#d48942";
      ctx.beginPath();
      ctx.arc(outX + outW * 0.65, outY + outH * 0.35, 6, 0, Math.PI * 2);
      ctx.fill();
      ctx.strokeStyle = "#261a16";
      ctx.lineWidth = 8;
      ctx.strokeRect(outX, outY, outW, outH);

      // Nástenné svietidlo SM_37_Sconce (Etapa 37: mimo dráhy 90° dverného krídla!)
      const scX = W * 0.56, scY = H * 0.36;
      ctx.fillStyle = "#2a2522";
      ctx.fillRect(scX - 8, scY - 16, 16, 32);
      ctx.fillStyle = this.state.sconceOn ? "#ffe6b3" : "#6c655d";
      ctx.fillRect(scX - 11, scY - 10, 22, 16);
      if (this.state.sconceOn) {
        const g = ctx.createRadialGradient(scX, scY, 4, scX, scY, W * 0.28);
        g.addColorStop(0, "rgba(255, 214, 142, 0.52)");
        g.addColorStop(1, "rgba(212, 137, 66, 0)");
        ctx.fillStyle = g;
        ctx.fillRect(0, 0, W, H);
      }

      // Stôl, stolička a radiátor pod oknom
      ctx.fillStyle = "#4a2f24";
      ctx.fillRect(W * 0.60, H * 0.63, W * 0.22, 12);
      ctx.fillRect(W * 0.62, H * 0.63, 10, H * 0.16);
      ctx.fillRect(W * 0.79, H * 0.63, 10, H * 0.16);
      // Liatinový radiátor
      ctx.fillStyle = "#8e887f";
      for (let r = 0; r < 9; r++) {
        ctx.fillRect(W * 0.14 + r * 13, H * 0.62, 8, H * 0.13);
      }
      // Okno na ulicu vľavo
      ctx.fillStyle = "#1c2630";
      ctx.fillRect(W * 0.12, H * 0.24, W * 0.15, H * 0.33);
      ctx.strokeStyle = "#d9c6a6";
      ctx.lineWidth = 5;
      ctx.strokeRect(W * 0.12, H * 0.24, W * 0.15, H * 0.33);
    },

    renderMinimap(canvas, theme) {
      if (!canvas) return;
      const ctx = canvas.getContext("2d");
      const W = canvas.width;
      const H = canvas.height;
      const isKiroshi = theme === "kiroshi";

      ctx.fillStyle = isKiroshi ? "#080c12" : "#101418";
      ctx.fillRect(0, 0, W, H);

      // Prístavný kanál S2–S1 vpravo
      ctx.fillStyle = isKiroshi ? "#0b2230" : "#1c2a30";
      ctx.fillRect(W * 0.76, 0, W * 0.24, H);

      // Mestské bloky (72 × 110 m mierka)
      ctx.fillStyle = isKiroshi ? "#161e29" : "#242220";
      ctx.fillRect(10, 10, W * 0.28, H * 0.44);
      ctx.fillRect(10, H * 0.64, W * 0.28, H * 0.30);
      ctx.fillRect(W * 0.50, 10, W * 0.22, H * 0.44);
      ctx.fillRect(W * 0.50, H * 0.64, W * 0.22, H * 0.30);

      // Dom č. 24 zvýraznený pôdorys interiéru
      ctx.fillStyle = isKiroshi ? "rgba(252,238,10,0.28)" : "rgba(212,137,66,0.32)";
      ctx.fillRect(W * 0.27, H * 0.34, W * 0.11, H * 0.19);
      ctx.strokeStyle = isKiroshi ? "#fcee0a" : "#d48942";
      ctx.lineWidth = 1;
      ctx.strokeRect(W * 0.27, H * 0.34, W * 0.11, H * 0.19);

      // Hlavná 24 m tepna (vertikálna) + bočná 12 m ulica + most S2-S1 (1,507 m)
      ctx.fillStyle = isKiroshi ? "#232e3d" : "#34383e";
      ctx.fillRect(W * 0.39, 0, W * 0.10, H);
      ctx.fillRect(0, H * 0.54, W * 0.88, H * 0.09);

      // Koľaj električky v strede tepny
      ctx.strokeStyle = isKiroshi ? "rgba(0,240,255,0.45)" : "rgba(217,198,166,0.35)";
      ctx.setLineDash([4, 3]);
      ctx.beginPath();
      ctx.moveTo(W * 0.44, 0);
      ctx.lineTo(W * 0.44, H);
      ctx.stroke();
      ctx.setLineDash([]);

      // GPS trasa k aktívnemu waypointu (GTA V štýl)
      ctx.strokeStyle = isKiroshi ? "#00f0ff" : "#6f94ad";
      ctx.lineWidth = 3;
      ctx.beginPath();
      ctx.moveTo(W * 0.41, H * 0.48);
      ctx.lineTo(W * 0.41, H * 0.585);
      ctx.lineTo(W * 0.83, H * 0.585);
      ctx.stroke();

      // Policajné SUV marker
      ctx.fillStyle = "#5ba8ff";
      ctx.fillRect(W * 0.40, H * 0.40, 6, 9);

      // Kužeľ kamery FOV 60° + šípka hráča
      const px = W * 0.385, py = H * 0.48;
      ctx.fillStyle = isKiroshi ? "rgba(0,240,255,0.18)" : "rgba(212,137,66,0.22)";
      ctx.beginPath();
      ctx.moveTo(px, py);
      ctx.lineTo(px - 22, py - 34);
      ctx.lineTo(px + 18, py - 34);
      ctx.closePath();
      ctx.fill();

      ctx.fillStyle = "#ffffff";
      ctx.beginPath();
      ctx.moveTo(px, py - 6);
      ctx.lineTo(px + 5, py + 5);
      ctx.lineTo(px, py + 2);
      ctx.lineTo(px - 5, py + 5);
      ctx.closePath();
      ctx.fill();
    },

    renderTacticalMap(canvas, theme) {
      if (!canvas) return;
      const dpr = Math.min(window.devicePixelRatio || 1, 2);
      const W = canvas.clientWidth || 760;
      const H = canvas.clientHeight || 420;
      if (canvas.width !== Math.floor(W * dpr) || canvas.height !== Math.floor(H * dpr)) {
        canvas.width = Math.floor(W * dpr);
        canvas.height = Math.floor(H * dpr);
      }
      const ctx = canvas.getContext("2d");
      ctx.save();
      ctx.scale(dpr, dpr);

      const isKiroshi = theme === "kiroshi";
      const st = this.state;

      // Celý región Błiańsk: 20 000 m (X) × 16 000 m (Y), pobrežie pri x = 18 600 m
      ctx.fillStyle = isKiroshi ? "#090e14" : "#14181b";
      ctx.fillRect(0, 0, W, H);

      // Baltské more (východ a severovýchod + záliv Mierzeja)
      ctx.fillStyle = isKiroshi ? "#0b202e" : "#223136";
      ctx.beginPath();
      ctx.moveTo(W * 0.78, 0);
      ctx.lineTo(W, 0);
      ctx.lineTo(W, H);
      ctx.lineTo(W * 0.89, H);
      ctx.lineTo(W * 0.84, H * 0.56);
      ctx.lineTo(W * 0.74, H * 0.30);
      ctx.closePath();
      ctx.fill();

      // Kosa Mierzeja (S3, +2,4 m)
      ctx.fillStyle = isKiroshi ? "#192634" : "#3a3c35";
      ctx.beginPath();
      ctx.moveTo(W * 0.82, H * 0.10);
      ctx.lineTo(W * 0.88, H * 0.06);
      ctx.lineTo(W * 0.93, H * 0.48);
      ctx.lineTo(W * 0.87, H * 0.49);
      ctx.closePath();
      ctx.fill();

      // Rieka / Prístavný kanál S2–S1 (+0,35 m)
      ctx.strokeStyle = isKiroshi ? "#12384f" : "#2b4047";
      ctx.lineWidth = 14;
      ctx.beginPath();
      ctx.moveTo(W * 0.18, H * 0.78);
      ctx.quadraticCurveTo(W * 0.52, H * 0.54, W * 0.82, H * 0.42);
      ctx.stroke();

      // 1 km súradnicová mriežka (20 × 16 km)
      ctx.strokeStyle = "rgba(255,255,255,0.055)";
      ctx.lineWidth = 1;
      for (let gx = 1; gx < 20; gx++) {
        const xx = (gx / 20) * W;
        ctx.beginPath(); ctx.moveTo(xx, 0); ctx.lineTo(xx, H); ctx.stroke();
      }
      for (let gy = 1; gy < 16; gy++) {
        const yy = (gy / 16) * H;
        ctx.beginPath(); ctx.moveTo(0, yy); ctx.lineTo(W, yy); ctx.stroke();
      }

      // 6 Sektorov Błiańska (S1–S6)
      const sectors = [
        { id: "S1 CENTRUM", sub: "+4,0 m · Dom č. 24 · Bursztyn", x: 0.59, y: 0.56, w: 0.18, h: 0.22, c: "#6b443c" },
        { id: "S2 PRÍSTAV", sub: "Doky · Žeriavy · Most 1,507 m", x: 0.55, y: 0.32, w: 0.20, h: 0.20, c: "#6f94ad" },
        { id: "S3 NÁBREŽIE & MIERZEJA", sub: "+2,4 m · Mólo 18 m · Borovice", x: 0.76, y: 0.18, w: 0.17, h: 0.34, c: "#5b7d73" },
        { id: "S4 SÍDLISKÁ & VILY", sub: "11-podl. paneláky (31 m)", x: 0.34, y: 0.42, w: 0.19, h: 0.25, c: "#9a8f7a" },
        { id: "S5 GÓRKI & KLINIKA", sub: "Svahy do +56 m · Ambulancia", x: 0.33, y: 0.15, w: 0.20, h: 0.23, c: "#8a3a32" },
        { id: "S6 VIDIEK & LETISKO", sub: "+7 až +10 m · Hangár", x: 0.06, y: 0.24, w: 0.25, h: 0.56, c: "#6d755d" }
      ];

      sectors.forEach((s) => {
        ctx.fillStyle = isKiroshi ? "rgba(0, 240, 255, 0.05)" : "rgba(217, 198, 166, 0.05)";
        ctx.fillRect(W * s.x, H * s.y, W * s.w, H * s.h);
        ctx.strokeStyle = isKiroshi ? "rgba(0, 240, 255, 0.35)" : s.c;
        ctx.lineWidth = 1.3;
        ctx.strokeRect(W * s.x, H * s.y, W * s.w, H * s.h);

        ctx.fillStyle = isKiroshi ? "#eaeff5" : "#ece5d8";
        ctx.font = "bold 11px sans-serif";
        ctx.fillText(s.id, W * s.x + 7, H * s.y + 15);
        ctx.fillStyle = isKiroshi ? "#89a3bd" : "#b7afa0";
        ctx.font = "10px monospace";
        ctx.fillText(s.sub, W * s.x + 7, H * s.y + 28);
      });

      // Vrstva: 7 km bulvár + električka
      if (st.mapLayers.transit) {
        ctx.strokeStyle = isKiroshi ? "#fcee0a" : "#d48942";
        ctx.lineWidth = 2.4;
        ctx.beginPath();
        ctx.moveTo(W * 0.16, H * 0.58);
        ctx.lineTo(W * 0.62, H * 0.63);
        ctx.lineTo(W * 0.85, H * 0.54);
        ctx.stroke();
      }

      // Vrstva: Plavebná trasa & Most S2–S1 (1,507 m)
      if (st.mapLayers.maritime) {
        ctx.strokeStyle = "#5ec8e5";
        ctx.setLineDash([5, 4]);
        ctx.lineWidth = 1.6;
        ctx.beginPath();
        ctx.moveTo(W * 0.48, H * 0.58);
        ctx.lineTo(W * 0.86, H * 0.38);
        ctx.stroke();
        ctx.setLineDash([]);
        ctx.fillStyle = "#5ec8e5";
        ctx.font = "bold 10px monospace";
        ctx.fillText("MOST S2–S1 [1,507 m]", W * 0.58, H * 0.50);
      }

      // Vrstva: Otvorené interiéry
      if (st.mapLayers.interiors) {
        const ints = [
          { x: 0.618, y: 0.674, lbl: "Dom č. 24" },
          { x: 0.665, y: 0.635, lbl: "Klub Bursztyn" },
          { x: 0.425, y: 0.255, lbl: "Klinika Górki" },
          { x: 0.185, y: 0.515, lbl: "Hangár S6" }
        ];
        ints.forEach((p) => {
          ctx.fillStyle = isKiroshi ? "#00f0ff" : "#d9c6a6";
          ctx.fillRect(W * p.x - 4, H * p.y - 4, 8, 8);
          ctx.fillText(p.lbl, W * p.x + 7, H * p.y + 3);
        });
      }

      // Vrstva: Policajné hliadky
      if (st.mapLayers.patrols) {
        [[0.612, 0.668], [0.585, 0.43], [0.44, 0.54]].forEach(([px, py]) => {
          ctx.strokeStyle = "#ff4d6d";
          ctx.lineWidth = 1.4;
          ctx.beginPath();
          ctx.arc(W * px, H * py, 9, 0, Math.PI * 2);
          ctx.stroke();
        });
      }

      // Pozícia hráča (12 365, 5 218) -> X/20000, 1 - Y/16000
      const plX = (st.playerWorldX / 20000) * W;
      const plY = (1 - st.playerWorldY / 16000) * H;
      const wpX = (st.waypointX / 20000) * W;
      const wpY = (1 - st.waypointY / 16000) * H;

      // Trasa Hráč -> Waypoint
      ctx.strokeStyle = isKiroshi ? "#00f0ff" : "#d48942";
      ctx.lineWidth = 2;
      ctx.setLineDash([6, 4]);
      ctx.beginPath();
      ctx.moveTo(plX, plY);
      ctx.lineTo(wpX, wpY);
      ctx.stroke();
      ctx.setLineDash([]);

      // Waypoint diamant
      ctx.save();
      ctx.translate(wpX, wpY);
      ctx.rotate(Math.PI / 4);
      ctx.fillStyle = isKiroshi ? "#fcee0a" : "#d48942";
      ctx.fillRect(-6, -6, 12, 12);
      ctx.strokeStyle = "#ffffff";
      ctx.lineWidth = 1.5;
      ctx.strokeRect(-6, -6, 12, 12);
      ctx.restore();

      // Hráč bod
      ctx.fillStyle = "#ffffff";
      ctx.beginPath();
      ctx.arc(plX, plY, 5, 0, Math.PI * 2);
      ctx.fill();

      // Mierka vľavo dole (2 km)
      const bar2km = (2000 / 20000) * W;
      ctx.strokeStyle = "#ece5d8";
      ctx.lineWidth = 2;
      ctx.beginPath();
      ctx.moveTo(14, H - 16);
      ctx.lineTo(14 + bar2km, H - 16);
      ctx.stroke();
      ctx.fillStyle = "#ece5d8";
      ctx.font = "bold 10px monospace";
      ctx.fillText("0          2,0 km (Mierka 20 × 16 km · JZ počiatok 0,0)", 14, H - 22);

      ctx.restore();
    }
  };
})();
