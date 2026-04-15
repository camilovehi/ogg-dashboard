function getColor(lag, status) {

  status = status.toLowerCase();

  if (status.includes("abend") || status.includes("error")) {
    return "crit";
  }

  if (status === "stopped") {
    return "warn";
  }

  if (status === "running") {
    const parts = lag.split(" ");
    const days = parseInt(parts[0].replace("d","")) || 0;
    const [hh, mm, ss] = parts[1].split(":").map(Number);

    const totalHours = days * 24 + hh + (mm / 60);

    if (totalHours < 2) return "ok";
    return "crit";
  }

  return "warn";
}

function toggleSection(id) {
  const el = document.getElementById(id);

  if (el.style.display === "none" || el.style.display === "") {
    el.style.display = "block";
  } else {
    el.style.display = "none";
  }
}
