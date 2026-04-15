function renderTable(title, items, targetId) {

  let rows = "";

  let hasCrit = false;
  let hasWarn = false;

  items.forEach(i => {
    let color = getColor(i.lag, i.status);

    if (color === "crit") hasCrit = true;
    if (color === "warn") hasWarn = true;

    rows += `
      <tr class="${color}">
        <td>${i.ip || '-'}</td>
        <td>${i.process}</td>
        <td>${i.status}</td>
        <td>${i.lag}</td>
      </tr>
    `;
  });

  let headerClass = "ok";

  if (hasCrit) headerClass = "crit";
  else if (hasWarn) headerClass = "warn";

  let display = hasCrit ? "block" : "none";

  let html = `
    <div class="section">

      <div class="header ${headerClass}" onclick="toggleSection('${targetId}_table')">
        ▶ ${title} (${items.length})
      </div>

      <div id="${targetId}_table" class="table-container" style="display:${display}">
        <table>
          <tr>
            <th>IP</th>
            <th>PROCESS</th>
            <th>STATUS</th>
            <th>LAG</th>
          </tr>
          ${rows}
        </table>
      </div>

    </div>
  `;

  document.getElementById(targetId).innerHTML = html;
}
