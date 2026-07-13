# Fetch MCP Bridge

`mcp-server-fetch` (the reference "fetch a URL" MCP server) only speaks
stdio. This tiny Docker image wraps it with
[`mcp-proxy`](https://github.com/sparfenyuk/mcp-proxy) so it's reachable over
HTTP — which is what Agent Manager's MCP Proxy registration needs.

Verified locally (see below): the container exposes both `/sse` and, more
importantly, **`/mcp`** speaking the modern streamable-http transport — the
same transport `langchain_mcp_adapters` and Scout's `mcp_tools.py` expect.

## What's inside

```dockerfile
FROM python:3.11-slim
RUN pip install --no-cache-dir mcp-proxy mcp-server-fetch
CMD mcp-proxy --port=${PORT} --host=0.0.0.0 -- python -m mcp_server_fetch
```

`mcp-proxy` spawns `python -m mcp_server_fetch` as a stdio subprocess and
fronts it with an HTTP server on `$PORT` (Render injects this env var
automatically).

## Deploy on Render

1. Push this project (or just this `fetch-mcp-bridge/` folder, as its own
   repo, or as a subfolder of a larger repo) to GitHub.
2. In the Render dashboard: **New +** -> **Web Service**.
3. Connect the GitHub repo.
4. Settings:
   - **Root Directory**: `fetch-mcp-bridge` (if this lives inside a bigger repo)
   - **Environment**: `Docker` (Render auto-detects the `Dockerfile`)
   - **Instance Type**: Free is fine for testing
5. Click **Create Web Service** and wait for the build + deploy to finish.
6. Once live, your MCP endpoint is:

   ```text
   https://<your-service-name>.onrender.com/mcp
   ```

   Use this exact URL (with `/mcp`) when registering the **Fetch** MCP Proxy
   in Agent Manager — see the main [scout-agent README](../scout-agent/README.md#step-2-register-two-mcp-proxies-in-agent-manager).

## Free-tier caveat

Render's free web services spin down after ~15 minutes of inactivity and
take 30-60s to wake back up on the next request. AMP's "Fetch Server Info"
call or Scout's first tool-discovery request after idle time may time out or
be slow on a cold start — retry once if that happens. Fine for testing; if
this needs to be always-warm, upgrade the Render instance type later.

## Verifying it yourself (optional)

```bash
docker build -t fetch-mcp-bridge .
docker run -d --name fetch-mcp-bridge -p 8123:8000 -e PORT=8000 fetch-mcp-bridge
curl -s -X POST http://localhost:8123/mcp \
  -H 'Content-Type: application/json' -H 'Accept: application/json, text/event-stream' \
  -d '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2025-06-18","capabilities":{},"clientInfo":{"name":"test","version":"1.0"}}}'
# -> returns a JSON-RPC result with serverInfo.name = "mcp-fetch"
docker rm -f fetch-mcp-bridge
```
