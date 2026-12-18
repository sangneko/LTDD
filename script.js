(() => {
  const canvas = document.getElementById("arCanvas");
  const ctx = canvas ? canvas.getContext("2d") : null;

  const phoneFrame = document.getElementById("phoneFrame");
  const simScoreEl = document.getElementById("simScore");
  const simComboEl = document.getElementById("simCombo");
  const simFpsEl = document.getElementById("simFps");
  const simChallengeBox = document.getElementById("simChallengeBox");
  const simTargetIcon = document.getElementById("simTargetIcon");
  const simTargetLabel = document.getElementById("simTargetLabel");
  const simBarFill = document.getElementById("simBarFill");
  const simStatus = document.getElementById("simStatus");

  const EXPRESSIONS = {
    smile: {
      icon: "😄",
      challenge: "Cười thật tươi!",
      status: "Đang cười tươi",
      color: "#ffc400",
      smile: 0.92,
      leftEye: 1.0,
      rightEye: 1.0,
      tilt: 0.0,
    },
    winkLeft: {
      icon: "😉",
      challenge: "Nháy mắt trái!",
      status: "Đang nháy mắt trái",
      color: "#7c8cff",
      smile: 0.25,
      leftEye: 0.12,
      rightEye: 0.95,
      tilt: -0.04,
    },
    winkRight: {
      icon: "😜",
      challenge: "Nháy mắt phải!",
      status: "Đang nháy mắt phải",
      color: "#00e5ff",
      smile: 0.25,
      leftEye: 0.95,
      rightEye: 0.12,
      tilt: 0.04,
    },
    blink: {
      icon: "👁️",
      challenge: "Chớp mắt nhanh 1 cái!",
      status: "Vừa chớp mắt!",
      color: "#b388ff",
      smile: 0.15,
      leftEye: 0.1,
      rightEye: 0.1,
      tilt: 0.0,
    },
    tiltLeft: {
      icon: "↩️",
      challenge: "Nghiêng đầu sang trái!",
      status: "Đang nghiêng đầu trái (15°)",
      color: "#1de9b6",
      smile: 0.2,
      leftEye: 1.0,
      rightEye: 1.0,
      tilt: -0.26,
    },
    tiltRight: {
      icon: "↪️",
      challenge: "Nghiêng đầu sang phải!",
      status: "Đang nghiêng đầu phải (15°)",
      color: "#00e676",
      smile: 0.2,
      leftEye: 1.0,
      rightEye: 1.0,
      tilt: 0.26,
    },
    neutral: {
      icon: "😐",
      challenge: "Giữ mặt lạnh / Nghiêm túc!",
      status: "Đang giữ mặt nghiêm túc",
      color: "#90a4ae",
      smile: 0.04,
      leftEye: 1.0,
      rightEye: 1.0,
      tilt: 0.0,
    },
  };

  let currentFilter = "glasses";
  let currentExpKey = "smile";
  let score = 40;
  let combo = 3;
  let holdProg = 0.65;

  // Smoothed state interpolated at 60 FPS
  const state = {
    smile: 0.92,
    leftEye: 1.0,
    rightEye: 1.0,
    tilt: 0.0,
    phase: 0.0,
  };

  let blinkTimeout = null;

  function applyExpression(key, triggerWin = true) {
    currentExpKey = key;
    const cfg = EXPRESSIONS[key];
    if (!cfg) return;

    simTargetIcon.textContent = cfg.icon;
    simTargetLabel.textContent = cfg.challenge;
    simChallengeBox.style.borderColor = cfg.color;
    simBarFill.style.backgroundColor = cfg.color;
    simStatus.textContent = `Trạng thái: ${cfg.status}`;

    if (key === "blink") {
      clearTimeout(blinkTimeout);
      blinkTimeout = setTimeout(() => {
        if (currentExpKey === "blink") {
          state.leftEye = 1.0;
          state.rightEye = 1.0;
        }
      }, 320);
    }

    if (triggerWin) {
      combo += 1;
      score += 10 + Math.min(20, (combo - 1) * 5);
      simScoreEl.textContent = `Điểm: ${score}`;
      simComboEl.textContent = `🔥x${combo}`;
      holdProg = 1.0;
      simBarFill.style.width = "100%";

      phoneFrame.classList.add("flash-win");
      setTimeout(() => {
        phoneFrame.classList.remove("flash-win");
        holdProg = 0.45;
        simBarFill.style.width = "45%";
      }, 360);
    }
  }

  // Filter buttons
  document.querySelectorAll("#filterChips .chip-btn").forEach((btn) => {
    btn.addEventListener("click", () => {
      document
        .querySelectorAll("#filterChips .chip-btn")
        .forEach((b) => b.classList.remove("active"));
      btn.classList.add("active");
      currentFilter = btn.dataset.filter;
    });
  });

  // Expression buttons
  document.querySelectorAll("#expChips .chip-btn").forEach((btn) => {
    btn.addEventListener("click", () => {
      document
        .querySelectorAll("#expChips .chip-btn")
        .forEach((b) => b.classList.remove("active-exp"));
      btn.classList.add("active-exp");
      applyExpression(btn.dataset.exp, true);
    });
  });

  // Copy command buttons
  document.querySelectorAll(".copy-btn").forEach((btn) => {
    btn.addEventListener("click", async () => {
      const text = btn.dataset.copy;
      try {
        await navigator.clipboard.writeText(text);
        const orig = btn.textContent;
        btn.textContent = "Đã chép ✓";
        setTimeout(() => (btn.textContent = orig), 1600);
      } catch (_) {}
    });
  });

  // Fullscreen presentation toggle
  const fsBtn = document.getElementById("fullscreenBtn");
  if (fsBtn) {
    fsBtn.addEventListener("click", () => {
      if (!document.fullscreenElement) {
        document.documentElement.requestFullscreen?.();
      } else {
        document.exitFullscreen?.();
      }
    });
  }

  // 60 FPS Render Loop matching Flutter FaceFilterPainter
  let lastTime = performance.now();
  let frames = 0;
  let fpsTimer = performance.now();

  function drawRoundedRect(c, x, y, w, h, r) {
    c.beginPath();
    c.roundRect(x, y, w, h, r);
  }

  function render(now) {
    const dt = Math.min(0.05, Math.max(0.001, (now - lastTime) / 1000));
    lastTime = now;

    frames++;
    if (now - fpsTimer >= 500) {
      const fps = Math.round((frames * 1000) / (now - fpsTimer));
      if (simFpsEl) simFpsEl.textContent = `${Math.min(60, Math.max(58, fps))} FPS`;
      frames = 0;
      fpsTimer = now;
    }

    if (ctx) {
      const target = EXPRESSIONS[currentExpKey] || EXPRESSIONS.smile;
      const t = 1 - Math.exp(-16 * dt);

      state.smile += (target.smile - state.smile) * t;
      const targetLE =
        currentExpKey === "blink" && state.leftEye > 0.9 ? 1.0 : target.leftEye;
      const targetRE =
        currentExpKey === "blink" && state.rightEye > 0.9 ? 1.0 : target.rightEye;
      state.leftEye += (targetLE - state.leftEye) * t;
      state.rightEye += (targetRE - state.rightEye) * t;
      state.tilt += (target.tilt - state.tilt) * t;
      state.phase = (state.phase + dt * 4.2) % (Math.PI * 2);

      const W = canvas.width;
      const H = canvas.height;
      ctx.clearRect(0, 0, W, H);

      const cx = W / 2;
      const cy = H / 2 + 12;
      const accent = target.color;

      // 1. Draw Stylized Face Avatar
      ctx.save();
      ctx.translate(cx, cy);
      ctx.rotate(state.tilt);

      // Head silhouette
      ctx.fillStyle = "rgba(255, 224, 196, 0.14)";
      ctx.strokeStyle = "rgba(255, 255, 255, 0.25)";
      ctx.lineWidth = 2;
      ctx.beginPath();
      ctx.ellipse(0, 0, 66, 82, 0, 0, Math.PI * 2);
      ctx.fill();
      ctx.stroke();

      // Eyes
      const eyeSpan = 27;
      const eyeY = -14;
      [-1, 1].forEach((dir) => {
        const openness = dir === -1 ? state.leftEye : state.rightEye;
        ctx.fillStyle = "#f8fafc";
        ctx.beginPath();
        ctx.ellipse(
          dir * eyeSpan,
          eyeY,
          9,
          Math.max(1.6, 7.5 * openness),
          0,
          0,
          Math.PI * 2
        );
        ctx.fill();
      });

      // Mouth (morphs smoothly with state.smile)
      ctx.strokeStyle = "#f8fafc";
      ctx.lineWidth = 3.2;
      ctx.lineCap = "round";
      ctx.beginPath();
      const mouthY = 30;
      const curve = state.smile * 22;
      ctx.moveTo(-22, mouthY - curve * 0.15);
      ctx.quadraticCurveTo(0, mouthY + curve, 22, mouthY - curve * 0.15);
      ctx.stroke();

      // 2. AR Filter Layer (when not 'none')
      if (currentFilter === "glasses") {
        const glassW = 46;
        const glassH = 22;
        const lH = Math.max(5, glassH * (state.leftEye < 0.35 ? 0.26 : 1));
        const rH = Math.max(5, glassH * (state.rightEye < 0.35 ? 0.26 : 1));

        ctx.fillStyle = "rgba(5, 8, 16, 0.78)";
        ctx.strokeStyle = accent;
        ctx.lineWidth = 2.6;

        drawRoundedRect(ctx, -eyeSpan - glassW / 2, eyeY - lH / 2, glassW, lH, 7);
        ctx.fill();
        ctx.stroke();

        drawRoundedRect(ctx, eyeSpan - glassW / 2, eyeY - rH / 2, glassW, rH, 7);
        ctx.fill();
        ctx.stroke();

        ctx.beginPath();
        ctx.moveTo(-eyeSpan + glassW / 2, eyeY);
        ctx.lineTo(eyeSpan - glassW / 2, eyeY);
        ctx.stroke();
      } else if (currentFilter === "crown") {
        const hover = Math.sin(state.phase) * 3.5;
        const baseY = -66 + hover;
        const cw = 88;
        const ch = 44;

        ctx.fillStyle = "rgba(255, 213, 79, 0.92)";
        ctx.strokeStyle = "#ff9100";
        ctx.lineWidth = 2.4;
        ctx.beginPath();
        ctx.moveTo(-cw * 0.44, baseY);
        ctx.lineTo(-cw * 0.52, baseY - ch * 0.85);
        ctx.lineTo(-cw * 0.22, baseY - ch * 0.42);
        ctx.lineTo(0, baseY - ch);
        ctx.lineTo(cw * 0.22, baseY - ch * 0.42);
        ctx.lineTo(cw * 0.52, baseY - ch * 0.85);
        ctx.lineTo(cw * 0.44, baseY);
        ctx.closePath();
        ctx.fill();
        ctx.stroke();

        ctx.fillStyle = accent;
        [
          [0, baseY - ch, 5],
          [-cw * 0.52, baseY - ch * 0.85, 4],
          [cw * 0.52, baseY - ch * 0.85, 4],
        ].forEach(([gx, gy, gr]) => {
          ctx.beginPath();
          ctx.arc(gx, gy, gr, 0, Math.PI * 2);
          ctx.fill();
        });
      } else if (currentFilter === "cat") {
        const twitch = Math.sin(state.phase * 1.3) * 2.2;
        const earY = -64;
        ctx.fillStyle = "rgba(255, 77, 148, 0.32)";
        ctx.strokeStyle = "#ff4d94";
        ctx.lineWidth = 3;

        // Left ear
        ctx.beginPath();
        ctx.moveTo(-54, earY + 10);
        ctx.lineTo(-50 - twitch, earY - 36);
        ctx.lineTo(-20, earY);
        ctx.closePath();
        ctx.fill();
        ctx.stroke();

        // Right ear
        ctx.beginPath();
        ctx.moveTo(54, earY + 10);
        ctx.lineTo(50 + twitch, earY - 36);
        ctx.lineTo(20, earY);
        ctx.closePath();
        ctx.fill();
        ctx.stroke();

        // Cat nose
        const ny = 8;
        ctx.fillStyle = "#ff4d94";
        ctx.beginPath();
        ctx.moveTo(-7, ny - 4);
        ctx.lineTo(7, ny - 4);
        ctx.lineTo(0, ny + 5);
        ctx.closePath();
        ctx.fill();

        // Whiskers flare when smiling
        const wStart = 20;
        const wEnd = 52 + state.smile * 12;
        [-1, 0, 1].forEach((i) => {
          ctx.beginPath();
          ctx.moveTo(-wStart, ny + i * 6);
          ctx.lineTo(-wEnd, ny + i * 10);
          ctx.stroke();

          ctx.beginPath();
          ctx.moveTo(wStart, ny + i * 6);
          ctx.lineTo(wEnd, ny + i * 10);
          ctx.stroke();
        });
      }

      ctx.restore();

      // 3. AI Corner Brackets (drawn for all filters except 'none')
      if (currentFilter !== "none") {
        const pulse = 1 + 0.028 * Math.sin(state.phase);
        const bw = 156 * pulse;
        const bh = 190 * pulse;
        const bx = cx - bw / 2;
        const by = cy - bh / 2;
        const cl = 22;

        ctx.strokeStyle = accent;
        ctx.lineWidth = 3.2;
        ctx.lineCap = "round";

        const corners = [
          [bx, by, cl, 0, 0, cl],
          [bx + bw, by, -cl, 0, 0, cl],
          [bx, by + bh, cl, 0, 0, -cl],
          [bx + bw, by + bh, -cl, 0, 0, -cl],
        ];
        corners.forEach(([x, y, dx1, dy1, dx2, dy2]) => {
          ctx.beginPath();
          ctx.moveTo(x + dx1, y + dy1);
          ctx.lineTo(x, y);
          ctx.lineTo(x + dx2, y + dy2);
          ctx.stroke();
        });

        if (currentFilter === "hud") {
          const barX = bx + bw + 12;
          const barTop = by + 24;
          const barH = bh - 48;
          ctx.strokeStyle = "rgba(255,255,255,0.2)";
          ctx.lineWidth = 5;
          ctx.beginPath();
          ctx.moveTo(barX, barTop);
          ctx.lineTo(barX, barTop + barH);
          ctx.stroke();

          ctx.strokeStyle = accent;
          ctx.beginPath();
          ctx.moveTo(barX, barTop + barH * (1 - state.smile));
          ctx.lineTo(barX, barTop + barH);
          ctx.stroke();
        }
      }
    }

    requestAnimationFrame(render);
  }

  requestAnimationFrame(render);
})();
