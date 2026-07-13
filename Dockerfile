FROM python:3.11-slim

RUN pip install --no-cache-dir mcp-proxy mcp-server-fetch

# Render (and most PaaS) inject $PORT at runtime; default to 8000 for local runs.
ENV PORT=8000
EXPOSE 8000

CMD ["sh", "-c", "mcp-proxy --port=${PORT} --host=0.0.0.0 -- python -m mcp_server_fetch"]
