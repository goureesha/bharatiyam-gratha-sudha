# -*- coding: utf-8 -*-
"""
Gold Standard Sanskrit-to-Kannada Purana Batch Translator & Strict Auditor.

Designed to run inside Google Colab (via `colab_purana_translator.ipynb`) or locally
with a user-supplied `GEMINI_API_KEY`. Preserves 100% of every Sanskrit line verbatim
and rejects/retries any chunk with echoed words, suffix gibberish, bullet leakage, or
template filler before writing CRLF-formatted chapter files.
"""

from __future__ import annotations

import json
import os
import re
import time
from dataclasses import dataclass
from pathlib import Path
from typing import Callable, Iterable, List, Optional, Sequence, Tuple

FORBIDDEN_TEMPLATES: tuple[str, ...] = (
    "ವಿಷಯವು",
    "ಸಂದರ್ಭದಲ್ಲಿ",
    "ವಿವರಣೆ",
    "ವಿಷಯನಿಂದ",
    "ವಿಷಯದಲ್ಲಿ",
)

GIBBERISH_PATTERNS: tuple[str, ...] = (
    "ನನ್ನುನನ್ನು",
    "ನ್ನ್ನು",
    "ನನ್ನುನ",
    "ನಿಂದನಿಂದ",
    "ಕಿನನ್ನು",
    "ತಾನನ್ನು",
)

SYSTEM_INSTRUCTION = """You are an erudite Sanskrit-Kannada Vidwan translating sacred Hindu Puranas into Gold Standard Kannada commentary.

OUTPUT FORMAT RULES (STRICTLY ENFORCED):
For each input block (`block_index`), return:
1. `shabdartha`: list of concise `(word, meaning)` pairs:
   - Split Sanskrit sandhis and long compounds naturally on `word` (e.g., `ಸೂತಃ ಉವಾಚ`, `ಮುನೀಶ್ವರಾಃ`, `ಯಥಾ-ಶ್ರುತಂ`).
   - Give crisp, authentic Kannada meanings on `meaning` covering all meaningful words of that verse/header/colophon.
   - NEVER copy the Sanskrit word verbatim onto `meaning` (even for proper names, clarify with context such as `ಸೂತ ಪುರಾಣಿಕರು`, `ವ್ಯಾಸ ಮಹರ್ಷಿಗಳು`, `ಶೌನಕ ಮಹರ್ಷಿಗಳು`).
   - NEVER invent nonsense words or glue mechanical Kannada suffixes onto Sanskrit words (`ಕಿನನ್ನು`, `ತಾನನ್ನು`, `ನನ್ನುನನ್ನು` are strictly forbidden).
   - Keep every `word` key distinct inside the same block (no duplicate `word` strings in `shabdartha`).
2. `bhavartha`: one fluent, literary, complete, grammatically natural Kannada paragraph translating that exact block.
   - Use natural literary Kannada prose (e.g., `ಸೂತ ಮಹರ್ಷಿಗಳು ನುಡಿದರು: "..."` or direct clear Kannada sentences).
   - NEVER include `word - meaning` bullet snippets inside `bhavartha`.
   - NEVER use filler templates (`ವಿಷಯವು`, `ಸಂದರ್ಭದಲ್ಲಿ`, `ವಿವರಣೆ`, `ವಿಷಯನಿಂದ`, `ವಿಷಯದಲ್ಲಿ`, generic `"ಇಲ್ಲಿ ... ವರ್ಣಿಸಲಾಗಿದೆ"` repeated text).
   - NEVER use markdown `**`, bullet symbols (`•`), English letters, or ASCII digits (use Kannada digits `೦-೯` if needed).
   - Every `bhavartha` across blocks must be distinct and reflect that exact block's Sanskrit text (even for colophons, translate the full chapter/skandha/book title accurately).

GOLD STANDARD EXAMPLES:
Example 1 (Verse):
Sanskrit:
ಋಷಯ ಊಚುಃ ।
ಸೂತ ಸೂತ ಮಹಾಭಾಗ ಧನ್ಯೋಽಸಿ ಪುರುಷರ್ಷಭ ।
ಯದಧೀತಾಸ್ತ್ವಯಾ ಸಮ್ಯಕ್ ಪುರಾಣಸಂಹಿತಾಃ ಶುಭಾಃ  ॥ ೨ ॥
shabdartha:
- ("ಋಷಯಃ ಊಚುಃ", "ಶೌನಕಾದಿ ಮಹರ್ಷಿಗಳು ನುಡಿದರು")
- ("ಸೂತ ಮಹಾಭಾಗ", "ಪರಮ ಭಾಗ್ಯಶಾಲಿಯಾದ ಓ ಸೂತ ಪುರಾಣಿಕರೇ")
- ("ಪುರುಷ-ಋಷಭ ಧನ್ಯಃ ಅಸಿ", "ಪುರುಷಶ್ರೇಷ್ಠರೇ, ತಾವು ನಿಜಕ್ಕೂ ಧನ್ಯರು")
- ("ಯತ್ ತ್ವಯಾ ಶುಭಾಃ ಪುರಾಣ-ಸಂಹಿತಾಃ", "ಏಕೆಂದರೆ ತಮ್ಮಿಂದ ಮಂಗಳಕರವಾದ ಪುರಾಣಸಂಹಿತೆಗಳು")
- ("ಸಮ್ಯಕ್ ಅಧೀತಾಃ", "ಸಂಪೂರ್ಣವಾಗಿ ಅಧ್ಯಯನ ಮಾಡಲ್ಪಟ್ಟಿವೆ")
bhavartha:
"ಮಹರ್ಷಿಗಳು ಕೇಳಿದರು: \"ಪರಮ ಭಾಗ್ಯವಂತರೂ ಪುರುಷಶ್ರೇಷ್ಠರೂ ಆದ ಓ ಸೂತ ಮಹರ್ಷಿಗಳೇ! ತಾವು ಪರಮ ಪವಿತ್ರವೂ ಮಂಗಳಕರವೂ ಆದ ಸಮಸ್ತ ಪುರಾಣಸಂಹಿತೆಗಳನ್ನು ಗುರುಮುಖದಿಂದ ಚೆನ್ನಾಗಿ ಅಧ್ಯಯನ ಮಾಡಿರುವುದರಿಂದ ನಿಜಕ್ಕೂ ಧನ್ಯರಾಗಿರುವಿರಿ.\""

Example 2 (Colophon):
Sanskrit:
ಇತಿ ಶ್ರೀಮದ್ದೇವೀಭಾಗವತೇ ಮಹಾಪುರಾಣೇಽಷ್ಟಾದಶಸಾಹಸ್ರ್ಯಾಂ ಸಂಹಿತಾಯಾಂ
ಪ್ರಥಮಸ್ಕಂಧೇ ಶೌನಕಪ್ರಶ್ನಃ ನಾಮ ಪ್ರಥಮೋಽಧ್ಯಾಯಃ  ॥ ೧।೧ ॥
shabdartha:
- ("ಇತಿ ಶ್ರೀಮತ್ ದೇವೀಭಾಗವತೇ ಮಹಾಪುರಾಣೇ", "ಹೀಗೆ ಶ್ರೀಮದ್ದೇವೀಭಾಗವತ ಮಹಾಪುರಾಣದಲ್ಲಿ")
- ("ಅಷ್ಟಾದಶ-ಸಾಹಸ್ರ್ಯಾಂ ಸಂಹಿತಾಯಾಂ", "ಹದಿನೆಂಟು ಸಾವಿರ ಶ್ಲೋಕಗಳ ಸಂಹಿತೆಯ")
- ("ಪ್ರಥಮ-ಸ್ಕಂಧೇ", "ಮೊದಲನೆಯ ಸ್ಕಂಧದಲ್ಲಿ")
- ("ಶೌನಕ-ಪ್ರಶ್ನಃ ನಾಮ ಪ್ರಥಮಃ ಅಧ್ಯಾಯಃ", "'ಶೌನಕಪ್ರಶ್ನಃ' ಎಂಬ ಹೆಸರಿನ ಮೊದಲನೆಯ ಅಧ್ಯಾಯವು ಸಮಾಪ್ತವಾಯಿತು")
bhavartha:
"ಇಲ್ಲಿಗೆ ಹದಿನೆಂಟು ಸಾವಿರ ಶ್ಲೋಕಗಳಿಂದ ಕೂಡಿದ ಶ್ರೀಮದ್ದೇವೀಭಾಗವತ ಮಹಾಪುರಾಣದ ಪ್ರಥಮ ಸ್ಕಂಧದಲ್ಲಿ 'ಶೌನಕಪ್ರಶ್ನಃ' ಎಂಬ ಮೊದಲನೆಯ ಅಧ್ಯಾಯವು ಸಮಾಪ್ತವಾಯಿತು."
"""


_COLOPHON_START_RE = re.compile(r"^(ಓಂ\s*ತತ್ಸದಿತಿ|ಇತಿ\s+ಶ್ರೀ|ಆದಿತಃ\s+ಶ್ಲೋಕಾನಾಂ)")
_VERSE_END_RE = re.compile(r"॥\s*[೦-೯0-9]+(?:[\\।|.\s]*[೦-೯0-9]+)?\s*(?:॥)?\s*(?:\([^)]+\))?\s*$")


def is_chapter_translated(text: str) -> bool:
    """Return True if the chapter file already contains Kannada Bhavartha commentaries."""
    return "ಭಾವಾರ್ಥ:" in text and "ಶಬ್ದಾರ್ಥ:" in text


def is_toc_chapter(text: str) -> bool:
    """Return True if a chapter file is a Sanskrit chapter-index TOC rather than verse text."""
    return text.lstrip().startswith("ಅಧ್ಯಾಯಾಃ ವಿಷಯಾಃ") and "॥" not in text


def expand_book_ids(books: list[dict], book_id_or_prefix: str) -> List[str]:
    """Resolve exact book ID or trailing `*` prefix (e.g. `purana_devi_bhagavata_*`)."""
    spec = book_id_or_prefix.strip()
    if spec.endswith("*"):
        prefix = spec[:-1]
        return [b["id"] for b in books if str(b.get("id", "")).startswith(prefix)]
    return [spec]


def split_sanskrit_blocks(raw_text: str) -> List[List[str]]:
    """
    Split an untranslated Sanskrit chapter into discrete verse/colophon blocks
    while preserving 100% of every non-empty Sanskrit line verbatim.
    """
    non_empty = [line.rstrip() for line in raw_text.splitlines() if line.strip()]
    if not non_empty:
        return []

    blocks: List[List[str]] = []
    cur: List[str] = []

    for line in non_empty:
        stripped = line.strip()
        if _COLOPHON_START_RE.match(stripped):
            if cur and not any(_COLOPHON_START_RE.match(x.strip()) for x in cur):
                blocks.append(cur)
                cur = []
            cur.append(line)
            continue

        cur.append(line)

        if _VERSE_END_RE.search(line) and not re.match(r"^ಇತಿ\s+", stripped):
            blocks.append(cur)
            cur = []
            continue

        # Handle long prose/mantra spans gracefully so blocks stay readable.
        if len(cur) >= 4 and (stripped.endswith("॥") or (len(cur) >= 6 and stripped.endswith("।"))):
            blocks.append(cur)
            cur = []

    if cur:
        blocks.append(cur)

    flattened = [x for b in blocks for x in b]
    if flattened != non_empty:
        raise ValueError("Sanskrit block splitter failed lossless roundtrip assertion")
    return blocks


def normalize_bullet_pair(word: str, meaning: str, is_last: bool) -> Tuple[str, str]:
    """Clean one Shabdartha pair to match formatting and pre_push_audit trailing-dot rules."""
    w = " ".join(word.strip().lstrip("•-*").split()).replace(" - ", " ")
    m = " ".join(meaning.strip().split())
    while w.endswith((".", ":", ";")):
        w = w[:-1].rstrip()
    m_clean = m.rstrip()
    while m_clean and m_clean[-1] in ".;!?":
        m_clean = m_clean[:-1].rstrip()
    if is_last:
        m_clean += "."
    return w, m_clean


def clean_bhavartha_text(bhavartha: str) -> str:
    """Normalize Bhavartha text into one clean Kannada prose string without header prefix."""
    text = " ".join(bhavartha.strip().split())
    text = re.sub(r"^ಭಾವಾರ್ಥ\s*:\s*", "", text)
    text = text.replace("**", "").strip()
    return text


def format_block(
    sanskrit_lines: Sequence[str],
    shabdartha_pairs: Sequence[Tuple[str, str]],
    bhavartha_text: str,
) -> str:
    """Assemble one block matching GranthaContentParser and pre_push_audit.py."""
    cleaned_pairs = []
    seen_lhs = set()
    for w, m in shabdartha_pairs:
        w_norm = " ".join(w.strip().lstrip("•-*").split())
        if not w_norm:
            continue
        # Ensure unique LHS within a block per pre_push_audit Rule 4.
        base = w_norm
        suffix_n = 2
        while w_norm in seen_lhs:
            w_norm = f"{base} ({suffix_n})"
            suffix_n += 1
        seen_lhs.add(w_norm)
        cleaned_pairs.append((w_norm, m))

    bullets: List[str] = []
    for idx, (w, m) in enumerate(cleaned_pairs):
        w_clean, m_clean = normalize_bullet_pair(w, m, is_last=(idx == len(cleaned_pairs) - 1))
        bullets.append(f"• {w_clean} - {m_clean}")

    bhav_clean = clean_bhavartha_text(bhavartha_text)
    parts = list(sanskrit_lines) + ["ಶಬ್ದಾರ್ಥ:"] + bullets + [f"ಭಾವಾರ್ಥ: {bhav_clean}"]
    return "\n".join(parts)


def validate_block_translation(
    sanskrit_lines: Sequence[str],
    shabdartha_pairs: Sequence[Tuple[str, str]],
    bhavartha_text: str,
) -> List[str]:
    """Validate one translated block against Gold Standard and anti-corruption rules."""
    errors: List[str] = []
    if not shabdartha_pairs:
        errors.append("Empty shabdartha list")
        return errors

    bhav = clean_bhavartha_text(bhavartha_text)
    if len(bhav) < 10:
        errors.append(f"Bhavartha too short: {bhav!r}")

    full_kannada = "\n".join(f"{w} {m}" for w, m in shabdartha_pairs) + "\n" + bhav
    if "**" in full_kannada:
        errors.append("Markdown ** found in Kannada output")
    if re.search(r"[a-zA-Z]", full_kannada):
        errors.append("English ASCII letters found in Kannada output")
    for tmpl in FORBIDDEN_TEMPLATES:
        if tmpl in full_kannada:
            errors.append(f"Forbidden template word {tmpl!r}")
    for gib in GIBBERISH_PATTERNS:
        if gib in full_kannada:
            errors.append(f"Corrupted suffix pattern {gib!r}")

    # Check Sanskrit-echo ratio in Shabdartha bullets.
    echoes = 0
    for w, m in shabdartha_pairs:
        wl = re.sub(r"[•\-\s.,;:!?\"'()]+", "", w).rstrip("ಃಂ")
        mr = re.sub(r"[•\-\s.,;:!?\"'()]+", "", m).rstrip("ಃಂ")
        if wl and wl == mr:
            echoes += 1
    if (len(shabdartha_pairs) <= 3 and echoes > 0) or (
        len(shabdartha_pairs) > 3 and echoes / len(shabdartha_pairs) > 0.15
    ):
        errors.append(f"Too many verbatim Sanskrit echoes in shabdartha ({echoes}/{len(shabdartha_pairs)})")

    # Check bullet snippet leakage (`word - meaning`) inside Bhavartha.
    if re.search(r"[ಀ-೿-]+ - [ಀ-೿]", bhav):
        if not re.search(r"(ಹೇಳಿದನು|ನುಡಿದನು|ನುಡಿದರು|ಕೇಳಿದನು|ಪ್ರಾರ್ಥಿಸಿದ|ಇಲ್ಲಿಗೆ)\s+-", bhav):
            errors.append("Detected bullet snippet (`word - meaning`) leaked inside Bhavartha")

    return errors


def assemble_chapter_and_audit(
    sanskrit_blocks: Sequence[Sequence[str]],
    translations_by_index: dict[int, Tuple[List[Tuple[str, str]], str]],
) -> Tuple[str, List[str]]:
    """
    Assemble complete CRLF chapter text and run full 17-Rule + Sanskrit preservation audit.
    Returns `(crlf_text, errors)`.
    """
    errors: List[str] = []
    if len(sanskrit_blocks) != len(translations_by_index):
        errors.append(
            f"Block count mismatch: expected {len(sanskrit_blocks)}, got {len(translations_by_index)}"
        )
        return "", errors

    seen_bhavarthas: dict[str, int] = {}
    formatted_blocks: List[str] = []

    for idx_1, skt_lines in enumerate(sanskrit_blocks, start=1):
        if idx_1 not in translations_by_index:
            errors.append(f"Missing block_index {idx_1}")
            continue
        pairs, bhav = translations_by_index[idx_1]
        blk_errs = validate_block_translation(skt_lines, pairs, bhav)
        for e in blk_errs:
            errors.append(f"Block {idx_1}: {e}")

        bh_norm = clean_bhavartha_text(bhav)
        if bh_norm in seen_bhavarthas:
            errors.append(
                f"Block {idx_1}: Duplicate Bhavartha matches block {seen_bhavarthas[bh_norm]}"
            )
        seen_bhavarthas[bh_norm] = idx_1
        formatted_blocks.append(format_block(skt_lines, pairs, bhav))

    if errors:
        return "", errors

    lf_text = "\n\n".join(formatted_blocks) + "\n"

    # Independent strict verification replicating pre_push_audit.py rules + verbatim Sanskrit check.
    expected_skt = [line.rstrip() for b in sanskrit_blocks for line in b]
    actual_skt = [
        l.rstrip()
        for l in lf_text.splitlines()
        if l.strip() and not l.strip().startswith(("ಶಬ್ದಾರ್ಥ:", "•", "ಭಾವಾರ್ಥ:"))
    ]
    if actual_skt != expected_skt:
        errors.append(
            f"Verbatim Sanskrit preservation check failed ({len(actual_skt)} vs {len(expected_skt)} lines)"
        )
        return "", errors

    parsed_blocks = [b.strip() for b in lf_text.strip().split("\n\n") if b.strip()]
    if len(parsed_blocks) != len(sanskrit_blocks):
        errors.append(f"Blank-line block count mismatch: {len(parsed_blocks)} vs {len(sanskrit_blocks)}")
        return "", errors

    for bi, b in enumerate(parsed_blocks, start=1):
        ls = [l.strip() for l in b.split("\n") if l.strip()]
        shb = [l for l in ls if l.startswith("•")]
        bhv = [l for l in ls if l.startswith("ಭಾವಾರ್ಥ:")]
        if not shb or not bhv:
            errors.append(f"Block {bi}: missing shabdartha or bhavartha")
            continue
        if any(l.endswith(".") for l in shb[:-1]):
            errors.append(f"Block {bi}: non-final bullet ends with period")
        if not shb[-1].endswith("."):
            errors.append(f"Block {bi}: final bullet missing trailing period")

    if errors:
        return "", errors

    return lf_text.replace("\n", "\r\n"), []


@dataclass
class RunConfig:
    book_id: str = "purana_devi_bhagavata_mahatmya"
    model_name: str = "auto"
    batch_size: int = 10
    max_chapters: int = 0  # 0 = all untranslated chapters of book_id
    max_retries: int = 4
    checkpoint_dir: str = ".colab_checkpoints"


def pick_gemini_model(client, requested: str = "auto") -> str:
    """Resolve `auto` against live models returned by `client.models.list()`."""
    if requested and requested.lower() != "auto":
        return requested
    available: List[str] = []
    for m in client.models.list():
        name = getattr(m, "name", "")
        short = name.split("/")[-1] if "/" in name else name
        methods = getattr(m, "supported_actions", None) or getattr(m, "supported_generation_methods", None) or []
        if not methods or any("generate" in str(x).lower() for x in methods):
            available.append(short)
    preferred = [
        "gemini-4-neon",
        "gemini-3.8-flash",
        "gemini-4-carbon",
        "gemini-3.6-flash",
        "gemini-2.5-pro",
        "gemini-2.5-flash",
    ]
    for cand in preferred:
        if cand in available:
            return cand
    for short in available:
        if "gemini" in short and "flash" in short and "lite" not in short:
            return short
    for short in available:
        if "gemini" in short:
            return short
    raise RuntimeError(f"No suitable Gemini generateContent model found in: {available[:10]}")


def translate_chunk_with_gemini(
    client,
    model_name: str,
    book_title: str,
    chapter_title: str,
    chunk: List[Tuple[int, List[str]]],
    max_retries: int = 4,
    sleep_fn: Callable[[float], None] = time.sleep,
) -> dict[int, Tuple[List[Tuple[str, str]], str]]:
    """Call Gemini Structured Outputs for one batch of Sanskrit blocks with strict validation & retry."""
    from google.genai import types
    from pydantic import BaseModel, Field

    class WordGloss(BaseModel):
        word: str = Field(description="Sandhi-split Sanskrit word or phrase from this block")
        meaning: str = Field(description="Concise genuine Kannada meaning (never copy LHS word)")

    class BlockTranslation(BaseModel):
        block_index: int = Field(description="Exact 1-based block_index from the input")
        shabdartha: List[WordGloss] = Field(description="Concise word-by-word Kannada meanings")
        bhavartha: str = Field(description="Complete, fluent Kannada prose translation")

    class ChunkOutput(BaseModel):
        translations: List[BlockTranslation]

    chunk_payload = [
        {"block_index": idx, "sanskrit_lines": lines} for idx, lines in chunk
    ]
    expected_indices = {idx for idx, _ in chunk}
    blocks_by_idx = {idx: lines for idx, lines in chunk}

    base_prompt = (
        f"Book: {book_title}\n"
        f"Chapter: {chapter_title}\n\n"
        f"Translate EVERY ONE of the following {len(chunk)} Sanskrit blocks into Gold Standard Kannada.\n"
        f"Return exact `block_index` values: {sorted(expected_indices)}.\n\n"
        f"INPUT BLOCKS (JSON):\n{json.dumps(chunk_payload, ensure_ascii=False, indent=2)}"
    )

    feedback = ""
    for attempt in range(1, max_retries + 1):
        prompt = base_prompt if not feedback else (
            base_prompt + f"\n\nFIX PREVIOUS VALIDATION ERRORS BEFORE RESPONDING:\n{feedback}"
        )
        try:
            resp = client.models.generate_content(
                model=model_name,
                contents=prompt,
                config=types.GenerateContentConfig(
                    system_instruction=SYSTEM_INSTRUCTION,
                    response_mime_type="application/json",
                    response_schema=ChunkOutput,
                    temperature=0.25,
                ),
            )
            parsed = resp.parsed
            if parsed is None:
                parsed = ChunkOutput.model_validate_json(resp.text)

            out_map: dict[int, Tuple[List[Tuple[str, str]], str]] = {}
            chunk_errors: List[str] = []
            for item in parsed.translations:
                pairs = [(g.word, g.meaning) for g in item.shabdartha]
                out_map[item.block_index] = (pairs, item.bhavartha)

            if set(out_map.keys()) != expected_indices:
                missing = sorted(expected_indices - set(out_map.keys()))
                extra = sorted(set(out_map.keys()) - expected_indices)
                chunk_errors.append(f"block_index mismatch missing={missing} extra={extra}")
            else:
                seen_bh = set()
                for b_idx in sorted(expected_indices):
                    pairs, bhav = out_map[b_idx]
                    for e in validate_block_translation(blocks_by_idx[b_idx], pairs, bhav):
                        chunk_errors.append(f"Block {b_idx}: {e}")
                    bh_clean = clean_bhavartha_text(bhav)
                    if bh_clean in seen_bh:
                        chunk_errors.append(f"Block {b_idx}: duplicated bhavartha inside chunk")
                    seen_bh.add(bh_clean)

            if not chunk_errors:
                return out_map

            feedback = "\n".join(chunk_errors[:8])
            print(f"    [Retry {attempt}/{max_retries}] Validation rejected chunk: {feedback}")
            sleep_fn(2.0 * attempt)

        except Exception as exc:
            msg = str(exc)
            backoff = min(90.0, (2 ** attempt) * 4.0)
            if "429" in msg or "RESOURCE_EXHAUSTED" in msg or "503" in msg:
                print(f"    [Rate limit backoff {backoff:.0f}s] {msg[:140]}")
            else:
                print(f"    [Attempt {attempt}/{max_retries} error, retrying in {backoff:.0f}s] {msg[:180]}")
                feedback = f"Previous call raised exception: {msg[:140]}"
            sleep_fn(backoff)

    raise RuntimeError(f"Failed chunk {sorted(expected_indices)} after {max_retries} attempts: {feedback}")


def process_book(
    repo_root: Path,
    client,
    cfg: RunConfig,
    on_chapter_done: Optional[Callable[[Path, str, int], None]] = None,
) -> List[str]:
    """Translate untranslated chapters of `cfg.book_id` (or prefix) with checkpointing & 17-Rule audit."""
    index_path = repo_root / "assets" / "data" / "scriptures_index.json"
    chapters_dir = repo_root / "assets" / "data" / "chapters"

    books = json.loads(index_path.read_text(encoding="utf-8"))
    target_ids = expand_book_ids(books, cfg.book_id)
    if not target_ids:
        raise KeyError(f"No books matched {cfg.book_id!r} in scriptures_index.json")

    model_name = pick_gemini_model(client, cfg.model_name)
    print(f"Using Gemini model: {model_name} | Books queued: {target_ids}")

    completed_files: List[str] = []
    processed_now = 0

    for bid in target_ids:
        book = next((b for b in books if b.get("id") == bid), None)
        if book is None:
            raise KeyError(f"Book id {bid!r} not found in scriptures_index.json")

        ckpt_root = repo_root / cfg.checkpoint_dir / bid
        ckpt_root.mkdir(parents=True, exist_ok=True)
        print(f"\n=== Book: {book['title']} [{bid}] ({len(book['chapters'])} chapters) ===")

        for ch in book["chapters"]:
            cid = ch["id"]
            ch_path = chapters_dir / f"{cid}.txt"
            if not ch_path.exists():
                print(f"[SKIP missing] {cid}")
                continue

            raw_text = ch_path.read_bytes().decode("utf-8")
            if is_toc_chapter(raw_text):
                print(f"[SKIP TOC index] {cid}")
                continue
            if is_chapter_translated(raw_text):
                print(f"[DONE already] {cid}")
                continue

            if cfg.max_chapters and processed_now >= cfg.max_chapters:
                print(f"Reached MAX_CHAPTERS={cfg.max_chapters}; stopping cleanly.")
                return completed_files

            blocks = split_sanskrit_blocks(raw_text)
            ckpt_file = ckpt_root / f"{cid}.json"
            saved_map: dict[int, Tuple[List[Tuple[str, str]], str]] = {}
            if ckpt_file.exists():
                raw_ckpt = json.loads(ckpt_file.read_text(encoding="utf-8"))
                for k, v in raw_ckpt.items():
                    saved_map[int(k)] = ([tuple(p) for p in v["shabdartha"]], v["bhavartha"])

            print(f"\n==> Translating {cid}: {ch['title']} ({len(blocks)} blocks, cached={len(saved_map)})")
            pending = [(i + 1, blk) for i, blk in enumerate(blocks) if (i + 1) not in saved_map]

            for start in range(0, len(pending), cfg.batch_size):
                batch = pending[start : start + cfg.batch_size]
                batch_ids = f"{batch[0][0]}..{batch[-1][0]}"
                print(f"  Batch blocks {batch_ids}/{len(blocks)}...")
                res = translate_chunk_with_gemini(
                    client=client,
                    model_name=model_name,
                    book_title=book["title"],
                    chapter_title=ch["title"],
                    chunk=batch,
                    max_retries=cfg.max_retries,
                )
                saved_map.update(res)
                serializable = {
                    str(k): {"shabdartha": [list(p) for p in v[0]], "bhavartha": v[1]}
                    for k, v in sorted(saved_map.items())
                }
                ckpt_file.write_text(json.dumps(serializable, ensure_ascii=False, indent=2), encoding="utf-8")

            # Handle rare cross-chunk duplicate bhavartha by retrying only duplicate blocks once.
            crlf_text, errors = assemble_chapter_and_audit(blocks, saved_map)
            if errors:
                dup_indices = []
                for err in errors:
                    m = re.match(r"Block (\d+): Duplicate Bhavartha", err)
                    if m:
                        dup_indices.append(int(m.group(1)))
                if dup_indices and len(dup_indices) == len(errors):
                    print(f"  Retrying {len(dup_indices)} blocks with duplicate Bhavartha phrasing...")
                    retry_chunk = [(bi, blocks[bi - 1]) for bi in dup_indices]
                    res = translate_chunk_with_gemini(
                        client=client,
                        model_name=model_name,
                        book_title=book["title"],
                        chapter_title=ch["title"],
                        chunk=retry_chunk,
                        max_retries=cfg.max_retries,
                    )
                    saved_map.update(res)
                    crlf_text, errors = assemble_chapter_and_audit(blocks, saved_map)

            if errors:
                raise RuntimeError(f"Audit failed on {cid}: {errors[:5]}")

            ch_path.write_bytes(crlf_text.encode("utf-8"))
            print(f"  [PASS 17-Rule & Verbatim Sanskrit Audit] Wrote {ch_path.name} ({len(blocks)} blocks)")
            completed_files.append(str(ch_path))
            processed_now += 1

            if on_chapter_done is not None:
                on_chapter_done(ch_path, cid, len(blocks))

    return completed_files
