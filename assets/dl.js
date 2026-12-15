let releases = [];

const channel = document.getElementById("channel");
const platform = document.getElementById("platform");
const version = document.getElementById("version");
const download = document.getElementById("download");

fetch("/cmods/version.json")
    .then(res => {
        if (!res.ok) throw new Error(`HTTP ${res.status}`);
        return res.json();
    })
    .then(data => {
        releases = data;

        const stable = releases.find(r => r.type === "Stable");
        const dev = releases.find(r => r.type === "Development");

        document.getElementById("latest-stable").textContent =
            stable
                ? `Latest ${stable.version} [Stable] BlocksC ${stable.blocksc}`
                : "JS & JSON is hell okay";

        document.getElementById("latest-dev").textContent =
            dev
                ? `latest ${dev.version} [Dev] BlocksC ${dev.blocksc}`
                : "JS & JSON is hell okay";

        updateVersions();
    })
    .catch(error => console.error("failed because #### you AAAAAAAAA:", error));

function updateVersions() {
    version.innerHTML = "";

    const filtered = releases.filter(
        r => r.type === channel.value
    );

    filtered.forEach(r => {
        const option = document.createElement("option");
        option.value = r.version;
        option.textContent = r.version;
        version.appendChild(option);
    });

    updateDownload();
}

function updateDownload() {
    const selected = releases.find(
        r => r.version === version.value
          && r.type === channel.value
    );

    const url = selected?.[platform.value];

    download.disabled = !url;

    download.onclick = url
        ? () => window.location.href = url
        : null;

    const alternative = document.getElementById("linux-alternative");
    const curl = document.getElementById("curl-command");

    alternative.hidden = platform.value !== "linux" || !url;

    if (platform.value === "linux" && url) {
        curl.textContent = `curl -fsSL "${url}" | sh`;
    }
}

channel.addEventListener("change", updateVersions);
version.addEventListener("change", updateDownload);
platform.addEventListener("change", updateDownload);
