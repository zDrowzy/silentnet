export default {
  async fetch(req, env) {
    const url = new URL(req.url);
    const target = new URL(env.ORIGIN + url.pathname + url.search);
    const headers = new Headers(req.headers);
    headers.set("X-Forwarded-Host", url.host);
    headers.delete("host");

    const upgrade = (req.headers.get("Upgrade") || "").toLowerCase() === "websocket";
    if (upgrade) {
      headers.set("Upgrade", "websocket");
      headers.set("Connection", "Upgrade");
      const res = await fetch(target.toString(), { method: "GET", headers });
      if (res.status !== 101 || !res.webSocket) {
        return new Response("ws upgrade failed", { status: 502 });
      }
      const [client, origin] = Object.values(res.webSocket);
      client.accept();
      res.webSocket.accept();
      client.addEventListener("message", e => { try { origin.send(e.data); } catch (e) {} });
      origin.addEventListener("message", e => { try { client.send(e.data); } catch (e) {} });
      const close = () => { try { client.close(); } catch (e) {} try { origin.close(); } catch (e) {} };
      client.addEventListener("close", close);
      origin.addEventListener("close", close);
      return new Response(null, { status: 101, webSocket: client });
    }

    const init = { method: req.method, headers,
      body: ["GET", "HEAD"].includes(req.method) ? undefined : req.body, redirect: "manual" };
    let res;
    try { res = await fetch(target.toString(), init); }
    catch (e) { return new Response("origin unreachable: " + e.message, { status: 502 }); }

    const out = new Headers(res.headers);
    const cookies = res.headers.getSetCookie ? res.headers.getSetCookie() : [];
    if (cookies.length) {
      out.delete("set-cookie");
      for (const c of cookies) out.append("set-cookie", c.replace(/;\s*Domain=[^;]+/i, ""));
    }
    return new Response(res.body, { status: res.status, headers: out });
  },
};
