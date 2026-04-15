async function loadData() {
  try {
    const [extractRes, pumpRes, replicatRes] = await Promise.all([
      fetch('data/extract.json?t=' + Date.now()),
      fetch('data/pump.json?t=' + Date.now()),
      fetch('data/replicat.json?t=' + Date.now())
    ]);

    const extract = await extractRes.json();
    const pump = await pumpRes.json();
    const replicat = await replicatRes.json();

    renderTable("EXTRACT", extract, "extract");
    renderTable("PUMP", pump, "pump");
    renderTable("REPLICAT", replicat, "replicat");

  } catch (err) {
    console.error("Error cargando datos:", err);
  }
}

/* =========================
   COLAPSABLE (ROBUSTO)
========================= */

document.addEventListener("click", (e) => {
  if (e.target.classList.contains("header")) {
    const section = e.target.closest(".section");
    section.classList.toggle("open");
  }
});

/* =========================
   INIT + REFRESH
========================= */

loadData();
/*
setInterval(loadData, 5000);
*/


