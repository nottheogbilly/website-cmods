document.addEventListener("DOMContentLoaded", () => {
    // Load Google Fonts
    const fontLinks = [
        {
            rel: "preconnect",
            href: "https://fonts.googleapis.com"
        },
        {
            rel: "preconnect",
            href: "https://fonts.gstatic.com",
            crossorigin: ""
        },
        {
            rel: "stylesheet",
            href: "https://fonts.googleapis.com/css2?family=Noto+Sans:wght@400;500;600;700&display=swap"
        }
    ];

    fontLinks.forEach(attributes => {
        const link = document.createElement("link");

        Object.entries(attributes).forEach(([key, value]) => {
            link.setAttribute(key, value);
        });

        document.head.appendChild(link);
    });

    // Load Navbar
    const navbar = document.createElement("div");
    navbar.id = "navbar";
    document.body.prepend(navbar);

    fetch("/assets/nav.html")
        .then(response => {
            if (!response.ok) throw new Error("Failed to load navbar");
            return response.text();
        })
        .then(html => navbar.innerHTML = html)
        .catch(error => console.error(error));
});