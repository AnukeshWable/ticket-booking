-- The Kafka consumer records each booking it emailed, so a redelivered message
-- (at-least-once delivery) doesn't send a second ticket.
CREATE TABLE sent_notifications (
    booking_id BIGINT      PRIMARY KEY REFERENCES bookings (id),
    sent_at    TIMESTAMPTZ NOT NULL DEFAULT now()
);
