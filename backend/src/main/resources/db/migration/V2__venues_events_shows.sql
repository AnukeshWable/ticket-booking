CREATE TABLE venues (
    id      BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name    VARCHAR(150) NOT NULL,
    city    VARCHAR(100) NOT NULL,
    address VARCHAR(300) NOT NULL
);

CREATE TABLE seats (
    id          BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    venue_id    BIGINT      NOT NULL REFERENCES venues (id) ON DELETE CASCADE,
    row_label   VARCHAR(5)  NOT NULL,
    seat_number INT         NOT NULL,
    category    VARCHAR(20) NOT NULL CHECK (category IN ('REGULAR', 'PREMIUM', 'VIP')),
    CONSTRAINT ux_seats_position UNIQUE (venue_id, row_label, seat_number)
);

CREATE TABLE events (
    id           BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    title        VARCHAR(200)  NOT NULL,
    description  VARCHAR(4000) NOT NULL,
    category     VARCHAR(20)   NOT NULL,
    duration_min INT           NOT NULL CHECK (duration_min > 0),
    organizer_id BIGINT        NOT NULL REFERENCES users (id),
    created_at   TIMESTAMPTZ   NOT NULL DEFAULT now()
);

CREATE INDEX ix_events_organizer ON events (organizer_id);
CREATE INDEX ix_events_category ON events (category);

CREATE TABLE shows (
    id         BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    event_id   BIGINT      NOT NULL REFERENCES events (id) ON DELETE CASCADE,
    venue_id   BIGINT      NOT NULL REFERENCES venues (id),
    start_time TIMESTAMPTZ NOT NULL,
    status     VARCHAR(20) NOT NULL CHECK (status IN ('SCHEDULED', 'CANCELLED'))
);

CREATE INDEX ix_shows_event ON shows (event_id);
CREATE INDEX ix_shows_venue_start ON shows (venue_id, start_time);
