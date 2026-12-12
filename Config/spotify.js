// >>> Spotify menu switch >>>
// Append after your existing main(config) in Clash Verge Rev.
;(() => {
  const previous = main;
  main = function (config, ...args) {
    const c = previous(config, ...args);
    const groups = c["proxy-groups"] || (c["proxy-groups"] = []);
    const listeners = c.listeners || (c.listeners = []);
    if (groups.some(g => g.name === "SpotifyRoute") ||
        listeners.some(l => l.name === "spotify-local" || Number(l.port) === 17896)) {
      return c;
    }

    // Explicitly list the original choices so GLOBAL never refers back to SpotifyRoute.
    if (!groups.some(g => g.name === "GLOBAL")) {
      const names = ["DIRECT", "REJECT", ...(c.proxies || []).map(p => p.name),
        ...groups.map(g => g.name)];
      groups.push({name: "GLOBAL", type: "select", proxies: names});
    }
    groups.push({
      name: "SpotifyRoute", type: "select", hidden: true, proxies: ["DIRECT", "GLOBAL"]
    });
    listeners.push({
      name: "spotify-local", type: "mixed", listen: "127.0.0.1",
      port: 17896, udp: false, proxy: "SpotifyRoute"
    });
    return c;
  };
})();
// <<< Spotify menu switch <<<
