---
name: flutter-networking
description: "Dio-based REST client: base configuration, JWT interceptors, token refresh, HTTP-to-app error mapping, retry strategy. Use when integrating or debugging API communication."
---

# Skill: Flutter Networking

## Technology

Use Dio for HTTP communication.

---

## API Client

Centralize:

- Base URL
- Headers
- Authentication
- Timeouts
- Error mapping
- Interceptors

---

## JWT

Handle:

- Access token
- Refresh token
- Expiration
- Refresh failure
- Logout

through a centralized authentication mechanism.

---

## Errors

Map HTTP errors to application-level errors.

Examples:

401 → Authentication error
403 → Permission error
404 → Not found
409 → Conflict
422 → Validation error
429 → Rate limited
5xx → Server error

---

## Retry

Retries must be intentional.

Do not blindly retry all requests.

Read/write operations require different retry strategies.

---

## Offline

Network failure must not automatically mean business failure
for offline-supported operations.

---

## Request Minimization & Aggregation Protocol (CRITICAL)

To prevent mobile network congestion, battery drain, and redundant API round-trips:

### 1. Composite / Aggregated Endpoints (Single-Trip Pattern)
- Never fire 4-6 fragmented REST requests on screen mount (e.g., separate calls for counts, tasks, shift, next event, venues summary).
- Combine related view models into a single aggregate endpoint (e.g., `GET /api/events/dashboard/` returning `hub_summary`, `counts`, `percentages`, `my_tasks`, and `my_shift`).
- Design backend queries with SQL aggregates (`Count(..., filter=Q(...))`) to resolve all KPI counts in a single query without N+1 overhead.

### 2. In-Memory Derivation Across Multi-View Screens
- When a screen displays multiple synchronized representations of the same dataset (e.g., MapLibre Map + Draggable List Sheet in Venues Hub):
  - Fetch the data **once** via the primary paginated list endpoint.
  - Build the Map's pins or GeoJSON locally in memory from that single list response.
  - Do not fire separate `GET /venues/` and `GET /venues/map/` requests for the same screen.

### 3. Zero-Request Tab Switching (`IndexedStack`)
- Maintain primary bottom-navigation tabs (`Home`, `Events`, `Guests`, `Tasks`) in an `IndexedStack`.
- Tapping bottom navigation tabs or Hub Tiles switches indices instantly with **zero network requests** and zero layout reflows.

### 4. Debounced Search with In-Flight Request Cancellation
- For live text input queries:
  - Debounce keystrokes by 350–400ms before dispatching remote queries.
  - Maintain a Dio `CancelToken` and cancel pending requests immediately when the query changes to prevent stale request races and backend throttling.
  - Prefer client-side Arabic-normalized text filtering for local tenant datasets before resorting to remote proxy calls.

### 5. Conditional & Event-Driven Polling
- Never poll endpoints unconditionally.
- Constrain polling strictly to live lifecycle states (e.g. 30s refresh only when `event.isLive`).
- Stop background timers immediately when the screen unmounts, user navigates away, or the event concludes.

---

## External Launcher Architecture (Real-Device Standard)

### 1. Centralized ExternalLauncher
All external interactions (WhatsApp messaging, Google Maps, Apple Maps, Waze, phone dialer, email, browser) MUST be dispatched through `ExternalLauncher` (`lib/src/core/utils/external_launcher.dart`). Never call `url_launcher` directly.

### 2. Android 11+ Package Visibility (Queries)
Android 11+ restricts querying other apps unless explicitly registered in `AndroidManifest.xml` under `<queries>` (`https`, `http`, `geo`, `whatsapp`, `DIAL`, `SENDTO`, `com.whatsapp`, `com.whatsapp.w4b`, `com.google.android.apps.maps`).

### 3. Never Gate HTTPS Launches on canLaunchUrl
Calling `canLaunchUrl` for HTTPS URLs on Android frequently returns `false` due to package filtering, causing silent failures. Directly launch HTTPS with `LaunchMode.externalApplication` or `LaunchMode.platformDefault`.

### 4. WhatsApp Number Formatting
`wa.me/` and `whatsapp://` URIs reject leading `+`, `00`, spaces, and dashes. Always process through `PhoneNormalizer.normalize()` to produce a pure international digit string (e.g. `966501234567`).

### 5. Fallback Chains
Always design multi-stage fallback cascades:
- Native URL Scheme (e.g. `whatsapp://send?phone=...`, `geo:lat,lng?q=...`)
- Web Fallback (e.g. `https://wa.me/...`, `https://www.google.com/maps/dir/...`, Apple Maps web)
- Clipboard copy fallback with `AppToast` notification if no app or browser is available


