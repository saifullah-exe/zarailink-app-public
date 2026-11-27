"""ZaraiDost brain: the RAG service behind the app's assistant (SDS Module 3, FR3.3).

    run.bat                      (or)  .venv\\Scripts\\python -m uvicorn app:app --port 8100

Endpoints
    POST /api/v1/assistant/chat      question + app context -> checked answer
    GET  /api/v1/assistant/search    ?q=...&crop=wheat   retrieval debug (top passages)
    POST /api/v1/assistant/reindex   reload the knowledge files without a restart
    GET  /health                     model server, knowledge size, retrieval mode

Set BRAIN_KEY in local.env to require the X-Brain-Key header (the backend
proxy sends it; see lib/frontend/module3_crop_advisory_backend.md).
"""

from __future__ import annotations

import hmac
import logging
import time

from fastapi import Depends, FastAPI, Header, HTTPException, Query
from fastapi.middleware.cors import CORSMiddleware

from brain import __version__
from brain.config import load_settings
from brain.pipeline import Brain
from brain.schemas import ChatReply, ChatRequest

logging.basicConfig(level=logging.INFO, format="%(asctime)s %(levelname)s %(name)s: %(message)s")
log = logging.getLogger("zarai_brain")

settings = load_settings()
app = FastAPI(title="ZaraiDost brain", version=__version__)
app.add_middleware(CORSMiddleware, allow_origins=settings.allowed_origins, allow_methods=["GET", "POST"],
                   allow_headers=["*"])

_brain: Brain | None = None


def brain() -> Brain:
    global _brain
    if _brain is None:
        _brain = Brain(settings)
    return _brain


def require_key(x_brain_key: str | None = Header(default=None)) -> None:
    if settings.brain_key and not hmac.compare_digest(x_brain_key or "", settings.brain_key):
        raise HTTPException(status_code=401, detail="bad or missing X-Brain-Key")


@app.post("/api/v1/assistant/chat", response_model=ChatReply, dependencies=[Depends(require_key)])
def chat(req: ChatRequest) -> ChatReply:
    t0 = time.perf_counter()
    reply = brain().answer(req)
    # Log the shape, never the farmer's question or context (privacy).
    log.info("chat lang=%s mode=%s source=%s flags=%s %dms", req.lang, req.input_mode, reply.source,
             ",".join(reply.flags) or "-", int((time.perf_counter() - t0) * 1000))
    return reply


@app.get("/api/v1/assistant/search", dependencies=[Depends(require_key)])
def search(q: str = Query(min_length=1, max_length=500), crop: str | None = None, k: int = Query(6, ge=1, le=20)):
    hits = brain().retriever.search(q, k=k, focus_crops=[crop] if crop else None)
    return {
        "mode": brain().retriever.mode,
        "hits": [
            {"id": h.passage.id, "title": h.passage.title, "score": round(h.score, 5), "crop": h.passage.crop,
             "topic": h.passage.topic, "bm25_rank": h.bm25_rank, "dense_rank": h.dense_rank,
             "text": h.passage.short(300)}
            for h in hits
        ],
    }


@app.post("/api/v1/assistant/reindex", dependencies=[Depends(require_key)])
def reindex():
    return {"passages": brain().reindex(), "mode": brain().retriever.mode}


@app.get("/health")
def health():
    b = brain()
    return {
        "status": "ok",
        "version": __version__,
        "passages": len(b.passages),
        "retrieval": b.retriever.mode,
        "llm": b.llm.health() if b.llm else {"enabled": False},
    }
