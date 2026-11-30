(function () {
  const STORES = {
    shuttle: {
      appStore: "https://apps.apple.com/tr/app/shuttle-live/id6772752037?l=tr",
      playStore: "https://play.google.com/store/apps/details?id=com.mikatechnology.BusTracker&hl=tr",
    },
    vibe: {
      appStore: "https://apps.apple.com/tr/app/vibecheck-dating/id6766612780?l=tr",
    },
    fresh: {
      appStore: "https://apps.apple.com/tr/app/freshstart/id6738893033?l=tr",
    },
    hud: {
      appStore: "https://apps.apple.com/tr/app/hud-car-speedometer/id6753988482?l=tr",
    },
    goruldu: {
      appStore: "https://apps.apple.com/tr/app/id6839817495",
    },
  };

  const TITLES = {
    shuttle: { tr: "Shuttle Live — Mika Technology", en: "Shuttle Live — Mika Technology" },
    vibe: { tr: "VibeCheck Dating — Mika Technology", en: "VibeCheck Dating — Mika Technology" },
    fresh: { tr: "FreshStart — Mika Technology", en: "FreshStart — Mika Technology" },
    hud: { tr: "HUD Car Speedometer — Mika Technology", en: "HUD Car Speedometer — Mika Technology" },
    goruldu: { tr: "Görüldü — Mika Technology", en: "Görüldü — Mika Technology" },
  };

  const DEFAULT_APP = "goruldu";

  const tabs = document.querySelectorAll(".app-tab");
  const panels = document.querySelectorAll(".app-panel");
  const storeHero = document.getElementById("app-store-hero");
  const playStoreHero = document.getElementById("play-store-hero");

  function currentLang() {
    return document.documentElement.lang === "en" ? "en" : "tr";
  }

  function applyStoreLink(el, url) {
    if (!el || !url) return;
    el.href = url;
    el.classList.remove("disabled");
    el.removeAttribute("aria-disabled");
    el.hidden = false;
  }

  function hideStoreLink(el) {
    if (!el) return;
    el.hidden = true;
  }

  function setActive(app) {
    if (!STORES[app]) app = DEFAULT_APP;

    document.body.dataset.app = app;

    tabs.forEach((tab) => {
      const on = tab.dataset.app === app;
      tab.classList.toggle("active", on);
      tab.setAttribute("aria-selected", on ? "true" : "false");
    });

    panels.forEach((panel) => {
      const on = panel.dataset.app === app;
      panel.hidden = !on;
      panel.classList.toggle("active", on);
    });

    const store = STORES[app];
    if (app === "shuttle") {
      applyStoreLink(storeHero, store.appStore);
      applyStoreLink(playStoreHero, store.playStore);
    } else {
      hideStoreLink(storeHero);
      hideStoreLink(playStoreHero);
    }

    document.querySelectorAll(".app-store-cta").forEach((el) => {
      applyStoreLink(el, store.appStore);
    });

    const privacyLink = document.querySelector('[data-i18n="footer-privacy"]');
    const supportLink = document.querySelector('[data-i18n="footer-support"]');
    if (privacyLink) privacyLink.setAttribute("href", app === "goruldu" ? "/goruldu-privacy.html" : "/privacy.html");
    if (supportLink) supportLink.setAttribute("href", app === "goruldu" ? "/goruldu-support.html" : "/support.html");

    const title = TITLES[app][currentLang()] || TITLES[app].tr;
    document.title = title;

    if (history.replaceState) {
      const hash = app === DEFAULT_APP ? "" : `#${app}`;
      history.replaceState(null, "", `${location.pathname}${hash}`);
    }

    const tabsEl = document.getElementById("app-tabs");
    if (tabsEl) {
      tabsEl.scrollIntoView({ behavior: "smooth", block: "nearest" });
    }
  }

  tabs.forEach((tab) => {
    tab.addEventListener("click", () => setActive(tab.dataset.app));
  });

  document.body.dataset.app = DEFAULT_APP;

  const hash = (location.hash || "").replace("#", "");
  setActive(STORES[hash] ? hash : DEFAULT_APP);

  document.addEventListener("langchange", () => {
    const app = document.body.dataset.app || DEFAULT_APP;
    const title = TITLES[app][currentLang()] || TITLES[app].tr;
    document.title = title;
  });
})();
