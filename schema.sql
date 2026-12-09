CREATE TABLE IF NOT EXISTS leads (
    id               BIGSERIAL PRIMARY KEY,
    name             TEXT NOT NULL,
    email            TEXT NOT NULL UNIQUE,
    phone            TEXT,
    service          TEXT,
    message          TEXT NOT NULL,
    category         TEXT CHECK (category IN ('hot', 'warm', 'cold')),
    score            INTEGER CHECK (score BETWEEN 0 AND 100),
    ai_summary       TEXT,
    status           TEXT NOT NULL DEFAULT 'new',
    created_at       TIMESTAMPTZ NOT NULL DEFAULT now(),
    replied_at       TIMESTAMPTZ,
    followup_sent_at TIMESTAMPTZ
);
