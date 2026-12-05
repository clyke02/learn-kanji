CREATE TABLE "card_states" ("card_id" TEXT NOT NULL, "fsrs_json" TEXT NOT NULL, "state" INTEGER NOT NULL, "stability" REAL NULL, "due_utc" INTEGER NOT NULL, "introduced_at" INTEGER NOT NULL, PRIMARY KEY ("card_id"));
CREATE TABLE "review_logs" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "card_id" TEXT NOT NULL, "rating" INTEGER NOT NULL, "reviewed_at" INTEGER NOT NULL, "duration_ms" INTEGER NOT NULL, "is_first" INTEGER NOT NULL CHECK ("is_first" IN (0, 1)));
CREATE TABLE "kanji_notes" ("literal" TEXT NOT NULL, "mnemonic" TEXT NULL, "meaning_override" TEXT NULL, "reading_override" TEXT NULL, PRIMARY KEY ("literal"));
CREATE TABLE "priority_queue" ("literal" TEXT NOT NULL, "added_at" INTEGER NOT NULL, PRIMARY KEY ("literal"));
CREATE TABLE "pending_lessons" ("literal" TEXT NOT NULL, "seen_at" INTEGER NOT NULL, PRIMARY KEY ("literal"));
CREATE TABLE "settings" ("key" TEXT NOT NULL, "value" TEXT NOT NULL, PRIMARY KEY ("key"));
