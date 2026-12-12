const assert = require("node:assert/strict");
const fs = require("node:fs");
const vm = require("node:vm");
const script = fs.readFileSync("Config/spotify.js", "utf8");
const context = {main: (config, profile) => ({...config, profile})};
vm.runInNewContext(script, context);
const apply = c => JSON.parse(JSON.stringify(context.main(c, "test")));

const sample = {
  mode: "global",
  proxies: [{name: "example"}],
  "proxy-groups": [{name: "original", type: "select", proxies: ["example"]}],
  rules: ["MATCH,original"]
};
const result = apply(sample);
assert.equal(result.profile, "test");
assert.equal(result.mode, "global");
assert.deepEqual(result.rules, sample.rules);
assert.deepEqual(result["proxy-groups"][1].proxies, ["DIRECT", "REJECT", "example", "original"]);
assert.deepEqual(result["proxy-groups"][2].proxies, ["DIRECT", "GLOBAL"]);
assert.deepEqual(result.listeners, [{
  name: "spotify-local", type: "mixed", listen: "127.0.0.1",
  port: 17896, udp: false, proxy: "SpotifyRoute"
}]);
assert.deepEqual(apply(result), result);
const custom = {name: "GLOBAL", type: "select", proxies: ["DIRECT"]};
assert.deepEqual(apply({"proxy-groups":[custom]})["proxy-groups"][0], custom);
for (const listener of [{name:"spotify-local"}, {port:17896}]) {
  assert.deepEqual(apply({listeners:[listener]}).listeners, [listener]);
}
console.log("Config tests passed");
