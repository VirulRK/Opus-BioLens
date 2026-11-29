const $ = (id) => document.getElementById(id);
let latestResponse = null;
let cameraStream = null;
let capturedBlob = null;
let activeMode = "pdf_upload";

function toast(msg) {
  const el = $("toast");
  el.textContent = msg;
  el.classList.remove("hidden");
  clearTimeout(window._t);
  window._t = setTimeout(() => el.classList.add("hidden"), 3500);
}

function esc(v) {
  return String(v ?? "")
    .replace(/&/g, "&amp;")
    .replace(/</g, "&lt;")
    .replace(/>/g, "&gt;");
}

// ---------------- ENGINE READINESS ----------------
async function checkEngines() {
  try {
    const res = await fetch("/ready");
    const d = await res.json();
    const parts = [
      `PyMuPDF: ${d.pymupdfInstalled ? "OK" : "Missing"}`,
      `PaddleOCR: ${d.paddleocrInstalled ? "OK" : "Not Installed"}`,
    ];
    $("engine-status").textContent = parts.join(" | ");
    $("engine-status").className = `pill ${d.pymupdfInstalled && d.paddleocrInstalled ? "pill-green" : "pill-amber"}`;
  } catch {
    $("engine-status").textContent = "Server Offline";
    $("engine-status").className = "pill pill-amber";
  }
}

// ---------------- MODE TABS ----------------
document.querySelectorAll(".mode-btn").forEach((btn) => {
  btn.onclick = () => {
    document.querySelectorAll(".mode-btn").forEach((b) => b.classList.remove("active"));
    btn.classList.add("active");
    activeMode = btn.dataset.mode;
    $("panel-pdf").classList.toggle("hidden", activeMode !== "pdf_upload");
    $("panel-photo").classList.toggle("hidden", activeMode !== "photo_upload");
    $("panel-camera").classList.toggle("hidden", activeMode !== "live_camera");
    if (activeMode !== "live_camera") stopCamera();
  };
});

// ---------------- RESULT SUB-TABS ----------------
document.querySelectorAll(".sub-btn").forEach((btn) => {
  btn.onclick = () => {
    document.querySelectorAll(".sub-btn").forEach((b) => b.classList.remove("active"));
    btn.classList.add("active");
    const v = btn.dataset.view;
    $("view-fulltext").classList.toggle("hidden", v !== "fulltext");
    $("view-pages").classList.toggle("hidden", v !== "pages");
    $("view-presidio").classList.toggle("hidden", v !== "presidio");
  };
});

// ---------------- PDF UPLOAD ----------------
$("pdf-file").onchange = () => {
  const f = $("pdf-file").files[0];
  $("pdf-filename").textContent = f ? `Selected: ${f.name} (${(f.size / 1024).toFixed(1)} KB)` : "No PDF selected.";
};

$("btn-submit-pdf").onclick = async () => {
  const f = $("pdf-file").files[0];
  if (!f) return toast("Please choose a PDF file first");
  await submitFile(f, "pdf_upload", $("btn-submit-pdf"));
};

// ---------------- PHOTO UPLOAD ----------------
$("photo-file").onchange = () => {
  const f = $("photo-file").files[0];
  $("photo-filename").textContent = f ? `Selected: ${f.name} (${(f.size / 1024).toFixed(1)} KB)` : "No photo selected.";
  if (f && f.type.startsWith("image/")) {
    $("photo-preview").src = URL.createObjectURL(f);
    $("photo-preview").classList.remove("hidden");
  } else {
    $("photo-preview").classList.add("hidden");
  }
};

$("btn-submit-photo").onclick = async () => {
  const f = $("photo-file").files[0];
  if (!f) return toast("Please choose a photo first");
  await submitFile(f, "photo_upload", $("btn-submit-photo"));
};

// ---------------- LIVE CAMERA ----------------
function stopCamera() {
  if (cameraStream) {
    cameraStream.getTracks().forEach((t) => t.stop());
    cameraStream = null;
  }
  $("camera-video").classList.add("hidden");
}

$("btn-start-camera").onclick = async () => {
  try {
    cameraStream = await navigator.mediaDevices.getUserMedia({
      video: { facingMode: "environment", width: { ideal: 1920 }, height: { ideal: 1080 } },
      audio: false,
    });
    const video = $("camera-video");
    video.srcObject = cameraStream;
    video.classList.remove("hidden");
    $("camera-placeholder").classList.add("hidden");
    $("camera-preview").classList.add("hidden");
    $("btn-capture-photo").classList.remove("hidden");
    $("btn-retake-photo").classList.add("hidden");
    $("btn-submit-camera").classList.add("hidden");
  } catch (err) {
    toast(`Camera unavailable: ${err.message}. Use the mobile capture input below.`);
  }
};

$("btn-capture-photo").onclick = () => {
  const video = $("camera-video");
  const canvas = $("camera-canvas");
  canvas.width = video.videoWidth || 1280;
  canvas.height = video.videoHeight || 720;
  canvas.getContext("2d").drawImage(video, 0, 0, canvas.width, canvas.height);
  canvas.toBlob((blob) => {
    capturedBlob = blob;
    $("camera-preview").src = URL.createObjectURL(blob);
    $("camera-preview").classList.remove("hidden");
    stopCamera();
    $("btn-capture-photo").classList.add("hidden");
    $("btn-retake-photo").classList.remove("hidden");
    $("btn-submit-camera").classList.remove("hidden");
  }, "image/jpeg", 0.95);
};

$("btn-retake-photo").onclick = () => {
  capturedBlob = null;
  $("btn-start-camera").click();
};

$("btn-submit-camera").onclick = async () => {
  if (!capturedBlob) return toast("Capture a photo first");
  const file = new File([capturedBlob], `live_capture_${Date.now()}.jpg`, { type: "image/jpeg" });
  await submitFile(file, "live_camera", $("btn-submit-camera"));
};

$("mobile-camera-input").onchange = async () => {
  const f = $("mobile-camera-input").files[0];
  if (f) await submitFile(f, "live_camera", $("btn-start-camera"));
};

// ---------------- RETAKE BUTTON ON BLOCKED RESULT ----------------
$("btn-retry-retake").onclick = () => {
  if (activeMode === "live_camera") {
    $("btn-start-camera").click();
  } else if (activeMode === "photo_upload") {
    $("photo-file").value = "";
    $("photo-preview").classList.add("hidden");
    $("photo-filename").textContent = "Select a clearer photo...";
    $("photo-file").click();
  } else {
    $("pdf-file").value = "";
    $("pdf-filename").textContent = "Select a clearer PDF...";
    $("pdf-file").click();
  }
};

// ---------------- SUBMIT TO FASTAPI ----------------
async function submitFile(file, submissionMethod, btnEl) {
  const fd = new FormData();
  fd.append("file", file);
  fd.append("submissionMethod", submissionMethod);
  const patRef = $("patient-ref").value.trim();
  if (patRef) fd.append("patientRef", patRef);

  const origLabel = btnEl.textContent;
  btnEl.disabled = true;
  btnEl.textContent = "Checking clarity & extracting...";

  try {
    const res = await fetch("/api/v1/ingest/report", { method: "POST", body: fd });
    const data = await res.json();
    if (!res.ok) throw new Error(data.detail || `Error ${res.status}`);
    renderResult(data);
    loadHistory();
    if (data.quality.decision === "accepted") {
      toast("Full text extracted and verified — ready for Presidio");
    } else {
      toast("Image unclear, shadowed, or low confidence — please retake");
    }
  } catch (err) {
    toast(err.message);
  } finally {
    btnEl.disabled = false;
    btnEl.textContent = origLabel;
  }
}

function renderResult(data) {
  latestResponse = data;
  const p = data.presidioPayload;
  const q = data.quality;

  $("result-empty").classList.add("hidden");
  $("result-area").classList.remove("hidden");

  // Only allow Presidio copy/download when quality gate PASSED
  $("export-actions").classList.toggle("hidden", !q.readyForPresidio);
  $("blocked-action-bar").classList.toggle("hidden", q.readyForPresidio);

  // Clean 2-outcome Quality Banner (Pass to Presidio OR Retake Required)
  const banner = $("quality-banner");
  if (q.decision === "accepted") {
    banner.className = "banner banner-green";
    banner.innerHTML = `<strong>Passed Quality Gate &mdash; Ready for Presidio</strong><div class="small mt-8">${esc(q.userActionMessage)}</div>`;
  } else {
    banner.className = "banner banner-amber";
    banner.innerHTML = `<strong>Please Retake Image &mdash; Blocked from Presidio</strong><div class="small mt-8">${esc(q.userActionMessage)}</div>`;
  }

  const clarityLabel = q.globalSharpness === null || q.globalSharpness === undefined
    ? "Digital PDF"
    : (q.hasShadowOrUnevenLighting
        ? `Shadow / Dim (${q.shadowTileCount} dark area)`
        : q.hasBlurryRegions
          ? `Blurry (${q.globalSharpness})`
          : `Sharp (${q.globalSharpness})`);

  $("result-meta").innerHTML = `
    <div class="meta-tile"><span>Decision</span><strong>${esc(q.decision)}</strong></div>
    <div class="meta-tile"><span>Effective Confidence</span><strong>${Math.round(q.effectiveConfidence * 100)}%</strong></div>
    <div class="meta-tile"><span>Readable Text</span><strong>${q.wordCount} words (${q.alnumCharCount} chars)</strong></div>
    <div class="meta-tile"><span>Weak Lines</span><strong>${q.lowConfidenceLineCount} / ${q.totalLines}</strong></div>
    <div class="meta-tile"><span>Image Clarity</span><strong>${esc(clarityLabel)}</strong></div>
    <div class="meta-tile"><span>Presidio Handoff</span><strong>${q.readyForPresidio ? (data.presidioHandoff.forwarded ? "Sent" : "Ready") : "Blocked"}</strong></div>
  `;

  if (p.warnings && p.warnings.length) {
    $("result-warnings").innerHTML = p.warnings.map((w) => `<div>&bull; ${esc(w)}</div>`).join("");
    $("result-warnings").classList.remove("hidden");
  } else {
    $("result-warnings").classList.add("hidden");
  }

  if (!q.readyForPresidio) {
    $("view-fulltext").textContent =
      "Partial or unreliable text is withheld from Presidio handoff to prevent missing medical values.\n\n" +
      `Reason: ${q.userActionMessage}`;
    $("view-pages").innerHTML = `<div class="notice">Per-page text withheld because this submission did not pass the quality gate (retake_required).</div>`;
  } else {
    $("view-fulltext").textContent = p.fullText;
    $("view-pages").innerHTML = (p.pages || []).map((pg) => `
      <div class="page-card">
        <div class="row-between">
          <strong>Page ${pg.pageNumber} (${esc(pg.source)})</strong>
          <span class="small muted">${pg.lineCount} lines &bull; ${Math.round(pg.confidence * 100)}% conf</span>
        </div>
        <pre class="output-box mt-8" style="max-height:180px">${esc(pg.text || "(empty)")}</pre>
      </div>
    `).join("");
  }

  $("view-presidio").textContent = JSON.stringify(p, null, 2);
}

// ---------------- EXPORT FOR PRESIDIO ----------------
$("btn-copy-text").onclick = async () => {
  if (!latestResponse || !latestResponse.quality.readyForPresidio) return;
  await navigator.clipboard.writeText(latestResponse.presidioPayload.fullText || "");
  toast("Full extracted text copied");
};

$("btn-copy-json").onclick = async () => {
  if (!latestResponse || !latestResponse.quality.readyForPresidio) return;
  await navigator.clipboard.writeText(JSON.stringify(latestResponse.presidioPayload, null, 2));
  toast("Presidio handoff JSON copied");
};

$("btn-download-json").onclick = () => {
  if (!latestResponse || !latestResponse.quality.readyForPresidio) return;
  const p = latestResponse.presidioPayload;
  const blob = new Blob([JSON.stringify(p, null, 2)], { type: "application/json" });
  const a = document.createElement("a");
  a.href = URL.createObjectURL(blob);
  a.download = `${p.reportId}_presidio_payload.json`;
  a.click();
};

// ---------------- HISTORY ----------------
async function loadHistory() {
  try {
    const res = await fetch("/api/v1/ingest/reports");
    const items = await res.json();
    const el = $("history-list");
    if (!items.length) {
      el.innerHTML = `<p class="muted small">No reports ingested in this session yet.</p>`;
      return;
    }
    el.innerHTML = items.map((item) => {
      const p = item.presidioPayload;
      const q = item.quality;
      const pillCls = q.decision === "accepted" ? "pill-green" : "pill-amber";
      return `
        <div class="page-card row-between">
          <div>
            <strong>${esc(p.filename)}</strong>
            <span class="pill ${pillCls}" style="margin-left:6px">${esc(q.decision)} (${Math.round(q.effectiveConfidence * 100)}%)</span>
            <span class="small muted"> &bull; ${esc(p.submissionMethod)} &bull; ${esc(p.engineUsed)}</span>
          </div>
          <div class="row-gap">
            <button class="btn btn-outline btn-sm" onclick="viewHistoryItem('${esc(p.reportId)}')">Inspect</button>
            <button class="btn btn-danger btn-sm" onclick="deleteHistoryItem('${esc(p.reportId)}')">Delete</button>
          </div>
        </div>
      `;
    }).join("");
  } catch {}
}

window.viewHistoryItem = async (id) => {
  const res = await fetch(`/api/v1/ingest/reports/${id}`);
  if (res.ok) renderResult(await res.json());
};

window.deleteHistoryItem = async (id) => {
  await fetch(`/api/v1/ingest/reports/${id}`, { method: "DELETE" });
  loadHistory();
  toast("Removed from session history");
};

$("btn-refresh-history").onclick = loadHistory;

checkEngines();
loadHistory();
