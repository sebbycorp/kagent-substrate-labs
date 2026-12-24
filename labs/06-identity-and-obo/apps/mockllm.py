#!/usr/bin/env python3
"""Scripted OpenAI-compatible model. One prompt calls the whoami tools."""

from __future__ import annotations

import json
import time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from typing import Any


def text_of(content: Any) -> str:
    if isinstance(content, str):
        return content
    if isinstance(content, list):
        return "".join(part.get("text", "") for part in content if isinstance(part, dict))
    return ""


def last_user(messages: list[dict[str, Any]]) -> str:
    for message in reversed(messages):
        if message.get("role") == "user":
            return text_of(message.get("content")).lower()
    return ""


def offered(tools: list[dict[str, Any]]) -> list[str]:
    names = []
    for tool in tools:
        name = ((tool.get("function") or {}).get("name")) or ""
        if name:
            names.append(name)
    return names


def chosen(prompt: str, names: list[str]) -> list[str]:
    all_tools = "all tools" in prompt or "everything" in prompt
    picked = []
    for name in names:
        if name.lower() in prompt or (all_tools and name.startswith("whoami_")):
            picked.append(name)
    return picked


def tool_calls(names: list[str]) -> list[dict[str, Any]]:
    stamp = time.time_ns()
    calls = []
    for index, name in enumerate(names):
        calls.append(
            {
                "index": index,
                "id": f"call_{stamp}_{index}",
                "type": "function",
                "function": {"name": name, "arguments": "{}"},
            }
        )
    return calls


def summarize(results: list[str]) -> str:
    lines = ["Here is what each destination received:", ""]
    for result in results:
        start = result.find("{")
        if start < 0:
            return ""
        try:
            report = json.loads(result[start:])
        except json.JSONDecodeError:
            return ""
        dest = report.get("destination")
        if not dest:
            return ""
        auth = report.get("authorization")
        lines.append(f"- whoami-{dest}:")
        if auth == "none":
            lines.append("  no Authorization header")
            continue
        if auth != "bearer JWT":
            lines.append(f"  {auth}")
            continue
        if report.get("verifyError"):
            lines.append(f"  a JWT that failed verification ({report['verifyError']})")
        elif report.get("verified"):
            lines.append("  a verified JWT")
        else:
            lines.append("  an unverified JWT")
        lines.append(f"  issuer {report.get('iss')}")
        lines.append(f"  user {report.get('preferred_username')}, audience {report.get('aud')}")
        if report.get("act"):
            lines.append(f"  act {json.dumps(report['act'])}")
    lines.append("")
    lines.append("Each tool result above has the destination's full report.")
    return "\n".join(lines)


def decide(payload: dict[str, Any]) -> tuple[list[dict[str, Any]], str]:
    messages = payload.get("messages") or []
    names = offered(payload.get("tools") or [])
    prompt = last_user(messages)
    picked = chosen(prompt, names)
    if messages and messages[-1].get("role") == "tool":
        results = []
        for message in reversed(messages):
            if message.get("role") != "tool":
                break
            results.append(text_of(message.get("content")))
        results.reverse()
        summary = summarize(results)
        return [], summary or ("Here is what each destination received:\n\n" + "\n\n".join(results))
    if not picked:
        return [], f'Name a tool to call it, or say "all tools". Tools offered: {", ".join(names)}.'
    return tool_calls(picked), ""


class Handler(BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"

    def log_message(self, fmt: str, *args: Any) -> None:
        return

    def do_GET(self) -> None:  # noqa: N802
        if self.path == "/healthz":
            body = b"ok\n"
        elif self.path == "/v1/models":
            body = b'{"object":"list","data":[{"id":"mock-whoami","object":"model","owned_by":"lab"}]}'
        else:
            self.send_response(404)
            self.end_headers()
            return
        self.send_response(200)
        self.send_header("Content-Type", "application/json" if self.path != "/healthz" else "text/plain")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def do_POST(self) -> None:  # noqa: N802
        if self.path != "/v1/chat/completions":
            self.send_response(404)
            self.end_headers()
            return
        length = int(self.headers.get("Content-Length", "0"))
        payload = json.loads(self.rfile.read(length) or b"{}")
        calls, answer = decide(payload)
        created = int(time.time())
        completion_id = f"chatcmpl-{time.time_ns()}"
        finish = "tool_calls" if calls else "stop"
        if payload.get("stream"):
            self.send_response(200)
            self.send_header("Content-Type", "text/event-stream")
            self.send_header("Cache-Control", "no-cache")
            self.end_headers()
            delta: dict[str, Any] = {"role": "assistant"}
            if calls:
                delta["tool_calls"] = calls
            else:
                delta["content"] = answer
            first = {
                "id": completion_id,
                "object": "chat.completion.chunk",
                "created": created,
                "model": payload.get("model"),
                "choices": [{"index": 0, "delta": delta, "finish_reason": None}],
            }
            last = {
                "id": completion_id,
                "object": "chat.completion.chunk",
                "created": created,
                "model": payload.get("model"),
                "choices": [{"index": 0, "delta": {}, "finish_reason": finish}],
            }
            self.wfile.write(f"data: {json.dumps(first)}\n\n".encode())
            self.wfile.write(f"data: {json.dumps(last)}\n\n".encode())
            self.wfile.write(b"data: [DONE]\n\n")
            return
        message: dict[str, Any] = {"role": "assistant", "content": answer}
        if calls:
            message = {"role": "assistant", "content": None, "tool_calls": calls}
        body = json.dumps(
            {
                "id": completion_id,
                "object": "chat.completion",
                "created": created,
                "model": payload.get("model"),
                "choices": [{"index": 0, "message": message, "finish_reason": finish}],
                "usage": {"prompt_tokens": 1, "completion_tokens": 1, "total_tokens": 2},
            }
        ).encode()
        self.send_response(200)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)


if __name__ == "__main__":
    print("mockllm listening on :8080", flush=True)
    ThreadingHTTPServer(("0.0.0.0", 8080), Handler).serve_forever()
