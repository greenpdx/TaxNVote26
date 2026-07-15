-- Per-account token epoch: bumped on password change / admin reset so all
-- previously-issued JWTs for that account are rejected immediately (the token
-- carries the epoch it was minted with; the auth layer compares on each request).
ALTER TABLE accounts ADD COLUMN token_epoch INTEGER NOT NULL DEFAULT 0;
