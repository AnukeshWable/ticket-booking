CREATE TABLE bookings (
    id              BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    user_id         BIGINT         NOT NULL REFERENCES users (id),
    show_id         BIGINT         NOT NULL REFERENCES shows (id),
    status          VARCHAR(20)    NOT NULL CHECK (status IN ('PENDING', 'CONFIRMED', 'CANCELLED', 'EXPIRED')),
    total_amount    NUMERIC(10, 2) NOT NULL CHECK (total_amount >= 0),
    -- Client-generated key: a retried "create booking" request returns the same booking.
    idempotency_key VARCHAR(64)    NOT NULL,
    expires_at      TIMESTAMPTZ    NOT NULL,
    created_at      TIMESTAMPTZ    NOT NULL DEFAULT now(),
    CONSTRAINT ux_bookings_idempotency_key UNIQUE (idempotency_key)
);

CREATE INDEX ix_bookings_user ON bookings (user_id, created_at DESC);
CREATE INDEX ix_bookings_pending_expiry ON bookings (expires_at) WHERE status = 'PENDING';

CREATE TABLE booking_seats (
    booking_id   BIGINT NOT NULL REFERENCES bookings (id) ON DELETE CASCADE,
    show_seat_id BIGINT NOT NULL REFERENCES show_seats (id),
    PRIMARY KEY (booking_id, show_seat_id)
);

CREATE TABLE payments (
    id                  BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    booking_id          BIGINT         NOT NULL REFERENCES bookings (id),
    provider_order_id   VARCHAR(64)    NOT NULL,
    -- Unique: the same captured payment (webhook retried, delivered twice) is applied once.
    provider_payment_id VARCHAR(64),
    status              VARCHAR(20)    NOT NULL CHECK (status IN ('CREATED', 'CAPTURED', 'FAILED', 'REFUND_PENDING')),
    amount              NUMERIC(10, 2) NOT NULL,
    created_at          TIMESTAMPTZ    NOT NULL DEFAULT now(),
    CONSTRAINT ux_payments_order UNIQUE (provider_order_id),
    CONSTRAINT ux_payments_provider_payment UNIQUE (provider_payment_id)
);

CREATE INDEX ix_payments_booking ON payments (booking_id);
