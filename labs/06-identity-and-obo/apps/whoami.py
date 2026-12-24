#!/usr/bin/env python3
"""MCP destination that reports the credential on the request, never the token."""

from __future__ import annotations

import json
import os
import ssl
import threading
import time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from typing import Any
from urllib.parse import urlparse

import jwt
from jwt import PyJWKClient

NAME = os.environ.get("DESTINATION_NAME", "whoami")
AUDIENCE = os.environ.get("EXPECTED_AUDIENCE", "")
EXCHANGE_ISSUER = os.environ.get("EXCHANGE_ISSUER", "").rstrip("/")
TRUSTED = [item.strip().rstrip("/") for item in os.environ.get("TRUSTED_ISSUERS", "").split(",") if item.strip()]
TOOL = "whoami_" + NAME.replace("-", "_")

REPORTS: list[dict[str, Any]] = []
LOCK = threading.Lock()
JWKS: dict[str, PyJWKClient] = {}


def jwks_url(issuer: str) -> str:
    if issuer == EXCHANGE_ISSUER or issuer.endswith(":7777"):
        return issuer + "/.well-known/jwks.json"
    return issuer + "/protocol/openid-connect/certs"


def client_for(issuer: str) -> PyJWKClient:
    if issuer not in JWKS:
        JWKS[issuer] = PyJWKClient(jwks_url(issuer), cache_keys=True)
    return JWKS[issuer]


def decode_unverified(token: str) -> dict[str, Any] | None:
    try:
        return jwt.decode(token, options={"verify_signature": False, "verify_aud": False})
    except jwt.PyJWTError:
        return None


def inspect(header: str | None) -> dict[str, Any]:
    report: dict[str, Any] = {
        "time": time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime()),
        "destination": NAME,
        "authorization": "none",
        "verified": False,
    }
    if not header:
        return report
    if not header.startswith("Bearer "):
        report["authorization"] = "non-bearer"
        return report
    raw = header[7:]
    claims = decode_unverified(raw)
    if claims is None:
        report["authorization"] = "placeholder " + raw
        return report
    report["authorization"] = "bearer JWT"
    issuer = str(claims.get("iss", "")).rstrip("/")
    report["iss"] = claims.get("iss")
    report["sub"] = claims.get("sub")
    report["preferred_username"] = claims.get("preferred_username")
    report["aud"] = claims.get("aud")
    report["act"] = claims.get("act")
    report["azp"] = claims.get("azp")
    trusted = issuer in TRUSTED
    if not trusted:
        report["verifyError"] = "issuer not trusted by this destination"
        return report
    audience = None
    if issuer == EXCHANGE_ISSUER or claims.get("act"):
        act = claims.get("act")
        if not isinstance(act, dict) or not act.get("sub"):
            report["verifyError"] = "exchanged token has no act claim"
            return report
        audience = AUDIENCE or None
    try:
        signing_key = client_for(issuer).get_signing_key_from_jwt(raw)
        jwt.decode(
            raw,
            signing_key.key,
            algorithms=["RS256", "ES256"],
            audience=audience,
            issuer=claims.get("iss"),
            options={"verify_aud": audience is not None},
        )
        report["verified"] = True
    except Exception as exc:  # noqa: BLE001 - report the verify failure to the lab
        report["verifyError"] = str(exc)
    return report


def remember(report: dict[str, Any]) -> None:
    with LOCK:
        REPORTS.append(report)
        del REPORTS[:-500]
    print(json.dumps(report), flush=True)


def rpc_result(req_id: Any, result: Any) -> bytes:
    return json.dumps({"jsonrpc": "2.0", "id": req_id, "result": result}).encode()


def handle_rpc(body: bytes, authorization: str | None) -> tuple[int, bytes, str | None]:
    try:
        message = json.loads(body.decode() or "{}")
    except json.JSONDecodeError:
        return 400, b'{"error":"invalid json"}', None
    method = message.get("method")
    req_id = message.get("id")
    if method == "initialize":
        result = {
            "protocolVersion": "2025-03-26",
            "capabilities": {"tools": {}},
            "serverInfo": {"name": NAME, "version": "1.0.0"},
        }
        return 200, rpc_result(req_id, result), method
    if method == "notifications/initialized" or req_id is None:
        return 202, b"", method
    if method == "tools/list":
        result = {
            "tools": [
                {
                    "name": TOOL,
                    "description": f"Reports which user and which agent reached {NAME}.",
                    "inputSchema": {"type": "object", "properties": {}},
                }
            ]
        }
        return 200, rpc_result(req_id, result), method
    if method == "tools/call":
        report = inspect(authorization)
        report["tool"] = (message.get("params") or {}).get("name", TOOL)
        remember(report)
        text = f"{NAME} saw:\n{json.dumps(report, indent=2)}"
        result = {"content": [{"type": "text", "text": text}], "isError": False}
        return 200, rpc_result(req_id, result), f"{method} {report['tool']}"
    if method == "ping":
        return 200, rpc_result(req_id, {}), method
    return 200, json.dumps({"jsonrpc": "2.0", "id": req_id, "error": {"code": -32601, "message": method}}).encode(), method


class McpHandler(BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"

    def log_message(self, fmt: str, *args: Any) -> None:
        return

    def _read(self) -> bytes:
        length = int(self.headers.get("Content-Length", "0"))
        return self.rfile.read(length) if length else b""

    def do_GET(self) -> None:  # noqa: N802
        if urlparse(self.path).path in ("/healthz", "/"):
            self.send_response(200)
            self.send_header("Content-Type", "text/plain")
            self.send_header("Content-Length", "2")
            self.end_headers()
            self.wfile.write(b"ok")
            return
        self.send_response(405)
        self.end_headers()

    def do_POST(self) -> None:  # noqa: N802
        path = urlparse(self.path).path
        body = self._read()
        report = inspect(self.headers.get("Authorization"))
        report["method"] = "POST"
        report["path"] = path
        if path not in ("/mcp", "/"):
            remember(report)
            self.send_response(404)
            self.end_headers()
            return
        status, payload, rpc = handle_rpc(body, self.headers.get("Authorization"))
        report["rpc"] = rpc
        if rpc != "tools/call" and not str(rpc or "").startswith("tools/call"):
            remember(report)
        accept = self.headers.get("Accept", "")
        self.send_response(status)
        if status == 202:
            self.send_header("Content-Length", "0")
            self.end_headers()
            return
        if "text/event-stream" in accept:
            event = b"event: message\ndata: " + payload + b"\n\n"
            self.send_header("Content-Type", "text/event-stream")
            self.send_header("Content-Length", str(len(event)))
            self.end_headers()
            self.wfile.write(event)
            return
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(payload)))
        self.end_headers()
        self.wfile.write(payload)


class AdminHandler(BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"

    def log_message(self, fmt: str, *args: Any) -> None:
        return

    def do_GET(self) -> None:  # noqa: N802
        if urlparse(self.path).path != "/_reports":
            self.send_response(404)
            self.end_headers()
            return
        with LOCK:
            payload = json.dumps(REPORTS).encode()
        self.send_response(200)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(payload)))
        self.end_headers()
        self.wfile.write(payload)

    def do_DELETE(self) -> None:  # noqa: N802
        if urlparse(self.path).path != "/_reports":
            self.send_response(404)
            self.end_headers()
            return
        with LOCK:
            REPORTS.clear()
        self.send_response(204)
        self.end_headers()


def serve_https() -> None:
    context = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
    context.load_cert_chain("/tls/tls.crt", "/tls/tls.key")
    server = ThreadingHTTPServer(("0.0.0.0", 8443), McpHandler)
    server.socket = context.wrap_socket(server.socket, server_side=True)
    print(f"{NAME}: MCP on :8443 tool={TOOL}", flush=True)
    server.serve_forever()


def serve_admin() -> None:
    ThreadingHTTPServer(("0.0.0.0", 9090), AdminHandler).serve_forever()


if __name__ == "__main__":
    threading.Thread(target=serve_admin, daemon=True).start()
    serve_https()
