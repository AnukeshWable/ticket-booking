-- One row per seat per show: the table every hold and booking competes for.
CREATE TABLE show_seats (
    id              BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    show_id         BIGINT        NOT NULL REFERENCES shows (id) ON DELETE CASCADE,
    seat_id         BIGINT        NOT NULL REFERENCES seats (id),
    status          VARCHAR(20)   NOT NULL CHECK (status IN ('AVAILABLE', 'HELD', 'BOOKED')),
    price           NUMERIC(10, 2) NOT NULL CHECK (price >= 0),
    held_by         BIGINT        REFERENCES users (id),
    hold_expires_at TIMESTAMPTZ,
    -- Optimistic-lock counter (JPA @Version). Every update does
    -- "... WHERE id = ? AND version = ?", so two writers can't both win.
    version         BIGINT        NOT NULL DEFAULT 0,
    CONSTRAINT ux_show_seats_show_seat UNIQUE (show_id, seat_id)
);

-- Lets the expiry job find stale holds without scanning every seat.
CREATE INDEX ix_show_seats_hold_expiry ON show_seats (hold_expires_at) WHERE status = 'HELD';
