# Event Ticket Booking Platform

A BookMyShow-style app: users browse events, pick seats on a live seat map, hold them for
10 minutes, pay, and get a QR ticket by email. This is my resume project. I'm a Java +
Angular developer with 2+ years of experience, and I need to be able to explain every part
of it in interviews.

## How to work with me (learning mode)

- Build one week of the plan at a time. Don't add features from later weeks.
- Before coding a feature, give me a short plan: what you'll build, which files, and why
  this approach over the alternative. Wait for my OK before big changes.
- After each feature, explain in plain words: the problem it solves, how it works inside,
  and one interview question it could lead to.
- Comment the *why* on non-obvious code (security, transactions, locking, idempotency).
  Don't comment the obvious.
- Prefer simple, readable code over clever code. No Lombok. Java records for DTOs.
- Run the build and tests after each change, and fix failures before moving on.
- When I say "quiz me", ask 3-5 interview questions about what we just built, then
  correct my answers.
- At the end of each feature, suggest a commit with a clear message.

## Tech stack

- Backend: Java 21, Spring Boot 4.1.x, Spring Security, JJWT 0.13 (jjwt-gson at runtime),
  Spring Data JPA, PostgreSQL, Flyway, Redis, Kafka (week 5), springdoc-openapi 3.x
- Frontend: Angular 22 (standalone components, signals, RxJS), Vitest
- Dev and ops: Docker Compose, GitHub Actions, k6, Spring Boot Actuator

Spring Boot 4 notes: the web starter is `spring-boot-starter-webmvc`. Flyway needs
`spring-boot-starter-flyway` plus `flyway-database-postgresql`. Jackson 3 uses
`tools.jackson` packages. Tests use `@MockitoBean` (`@MockBean` is gone).

## Layout

- `backend/`: Maven project, base package `com.ticketbooking`, organized by feature:
  `auth`, `user`, `event`, `booking`, `payment`, `security`, `common`, `config`
- `frontend/`: Angular app with `core/` (auth service, interceptor, guards) and
  `features/` (one folder per area: auth, events, booking, admin)
- `docker-compose.yml` at the root

## Architecture rules

- Controllers stay thin: HTTP, validation, DTOs. Business rules and `@Transactional` live in
  services. Repositories only access data.
- Never return JPA entities from controllers; map them to DTO records.
- Schema changes only through new Flyway migrations (`V<n>__description.sql`). Never edit a
  migration that has already run. `ddl-auto=validate`, `open-in-view=false`.
- Every error is an RFC 9457 `ProblemDetail` (`application/problem+json`) from one
  `@RestControllerAdvice`. Errors from security filters use the same format.
- Config comes from environment variables with local-dev defaults. No real secrets in Git.

## Authentication design

- Access token: JWT, 15 minutes, returned in the response body, kept in memory in Angular.
- Refresh token: random value, 7 days, sent in an `HttpOnly`, `Secure`, `SameSite=Strict`
  cookie scoped to `/api/auth`. Stored in the database only as a SHA-256 hash. Rotated on
  every refresh. Reuse detection: presenting a revoked token revokes all of that user's
  tokens. Use `noRollbackFor` so that revocation commits even though an exception is thrown.
- Passwords: BCrypt, 8-72 characters (BCrypt's limit is 72 bytes).
- The JWT filter extends `OncePerRequestFilter` and is NOT a `@Component` (Spring Boot would
  also register it as a plain servlet filter). Create it in `SecurityConfig` and add it with
  `addFilterBefore`.
- The global exception handler must handle `AccessDeniedException` (403) and
  `AuthenticationException` (401) explicitly, so a catch-all handler doesn't turn them into 500.
- Roles: USER, ORGANIZER, ADMIN. Check them with both URL rules and `@PreAuthorize`.
- An admin account is created on startup from `app.admin.*` config if it doesn't exist.
- Angular: a functional interceptor attaches the token and, on a 401, makes one shared
  refresh call and retries the request. Restore the session on app start by calling refresh.
  Guards are only for user experience; the server enforces access.
- The Angular dev server proxies `/api` to `http://localhost:8080` (`proxy.conf.json`), so
  the cookie is same-origin.

## Data model

| Table | Key columns |
| --- | --- |
| users | id, name, email (unique), password_hash, role, created_at |
| refresh_tokens | id, user_id, token_hash (unique), expires_at, revoked, created_at |
| venues | id, name, city, address |
| seats | id, venue_id, row_label, seat_number, category |
| events | id, title, description, category, duration_min, organizer_id |
| shows | id, event_id, venue_id, start_time, status |
| show_seats | id, show_id, seat_id, status (AVAILABLE/HELD/BOOKED), price, held_by, hold_expires_at, version |
| bookings | id, user_id, show_id, status (PENDING/CONFIRMED/CANCELLED/EXPIRED), total_amount, idempotency_key (unique), created_at |
| booking_seats | booking_id, show_seat_id |
| payments | id, booking_id, provider_order_id, provider_payment_id (unique), status, amount |

`show_seats` is the heart of the project. Add a unique index on `(show_id, seat_id)`.

## Key design decisions (keep these)

- Seat holds: Redis `SET hold:{showId}:{seatId} {userId} NX EX 600`, then mark HELD in
  PostgreSQL inside a transaction with `@Version` optimistic locking. The database is the
  source of truth. A lost race returns 409 Conflict.
- Event listings are cached in Redis (cache-aside, evict on write, TTL as a safety net).
  Never cache seat availability.
- Payments: the server calculates the price, verifies Razorpay signatures, and confirms
  bookings from the webhook (not the browser redirect). Idempotency comes from a unique
  `provider_payment_id` and an `Idempotency-Key` header on booking creation.
- Notifications: publish `BookingConfirmed` to Kafka after commit
  (`@TransactionalEventListener(phase = AFTER_COMMIT)`). The consumer is idempotent, with
  retries and a dead-letter topic.
- Live seat updates: STOMP topic `/topic/shows/{showId}/seats`.

## Build plan

1. Setup and auth: repo, Docker Compose (PostgreSQL, Redis), Flyway, register/login/refresh/
   logout, roles, global exception handler. Angular login/register, auth service,
   interceptor, guards.
2. Events, venues, shows: CRUD for organizers and admins, DTO validation, search with
   pagination, Redis cache for listings, Swagger UI. Angular event list with
   `debounceTime` + `switchMap` search, lazy routes.
3. Seat map and holds: generate show_seats, seat map API, hold API (Redis + `@Version`),
   `@Scheduled` release of expired holds, a 50-thread concurrency test. Angular seat grid
   with a countdown timer.
4. Booking and payments: PENDING booking with idempotency key, Razorpay test mode,
   signature check, webhook, mark seats BOOKED or release them. Angular checkout and
   My Bookings.
5. Kafka notifications: KRaft in Compose, after-commit event, QR (ZXing) + email (Mailpit),
   retries + DLT, cancel booking.
6. Real-time and polish: STOMP updates, live seat map, signals, `OnPush`, organizer
   dashboard.
7. Tests and delivery: JUnit 5 + Mockito, Testcontainers (PostgreSQL, Redis, Kafka), Angular
   tests, multi-stage Dockerfiles, GitHub Actions, deployment.
8. Prove it: k6 load test of seat holds, Actuator, README with an architecture diagram,
   demo video, resume bullets with real numbers.

## Commands

- Infrastructure: `docker compose up -d`
- Backend: `cd backend && mvn spring-boot:run` · tests: `mvn test`
- Frontend: `cd frontend && npm start` · tests: `npm test` · build: `npm run build`
- Swagger UI: http://localhost:8080/swagger-ui.html
