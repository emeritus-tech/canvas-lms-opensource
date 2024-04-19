# User notifications API (`Em::UserNotificationsController`)

JSON API v1 routes are defined in `config/routes/em.rb` (inside `ApiRouteSet::V1`). All paths are under:

```text
/api/v1/user_notifications
```

Canvas applies a **JSON format** constraint; use `.json` or `Accept: application/json`.

## Authentication

- **`require_user`**: caller must be authenticated (session or API token like other v1 APIs).

There is **no** `authorized_action` in this controller; treat visibility and abuse risk according to your deployment policies.

---

## List notifications

**`GET /api/v1/user_notifications.json`**

**Query parameters**: a nested **`filters`** hash is required for the branches implemented in the controller:

| `filters[...]`   | Behavior |
|------------------|----------|
| `filters[email]` | Paginate `Em::UserNotification` where `email` matches. |
| `filters[course_id]` | Paginate where `course_id` matches. |
| `filters[include]=all` | Paginate **all** notifications (unscoped). |

Only one of these modes is selected by the `if` / `elsif` chain (email wins over course_id over `include=all`).

**Examples**

```http
GET /api/v1/user_notifications.json?filters[email]=learner@school.edu
Authorization: Bearer <access_token>
```

```http
GET /api/v1/user_notifications.json?filters[course_id]=12345
Authorization: Bearer <access_token>
```

```http
GET /api/v1/user_notifications.json?filters[include]=all
Authorization: Bearer <access_token>
```

**Example (`curl`, by email)**

```bash
curl -sS -G 'https://<canvas-host>/api/v1/user_notifications.json' \
  --data-urlencode 'filters[email]=learner@school.edu' \
  -H 'Authorization: Bearer <access_token>'
```

**Response**

- Paginated JSON array of notification records (Canvas `Api.paginate` metadata included where applicable).
- If no branch matches, the controller may respond with an empty array or **400** if `filters` is missing and an exception is raised.

---

## Create notification

**`POST /api/v1/user_notifications.json`**

**Body (JSON)**: nested under **`user_notification`** (strong parameters). Permitted fields include:

`subject`, `icon`, `message`, `start_at`, `end_at`, `workflow_state`, `course_id`, `author_id`, `user_id`, `email`, `state`

The controller also sets:

- `account_id` — from `@current_user.account`
- `author_id` — `@current_user.id`
- `workflow_state` — `'active'`
- `state` — `'unread'`
- `user_id` — resolved from `user_by_email` when it differs from submitted `user_id`
- `icon` — defaults to `'error'` if omitted

**Example**

```json
{
  "user_notification": {
    "email": "learner@school.edu",
    "subject": "Reminder",
    "message": "<p>Your session starts soon.</p>",
    "start_at": "2026-04-08T10:00:00Z",
    "end_at": "2026-04-09T10:00:00Z",
    "course_id": 12345
  }
}
```

**Example (`curl`)**

```bash
curl -sS -X POST 'https://<canvas-host>/api/v1/user_notifications.json' \
  -H 'Authorization: Bearer <access_token>' \
  -H 'Content-Type: application/json' \
  -d '{"user_notification":{"email":"learner@school.edu","subject":"Reminder","message":"Hello","start_at":"2026-04-08T10:00:00Z","end_at":"2026-04-09T10:00:00Z"}}'
```

**Responses**

- **200** — JSON body is the created `Em::UserNotification`.
- **400** — `{ "errors": [ "..."] }` when validation fails.

**Model validations** (see `app/models/em/user_notification.rb`): presence of `start_at`, `end_at`, `subject`, `message`, `account_id`, `email`; email must match an existing user pseudonym or active email communication channel; subject uniqueness scoped to user and time window; message/subject length limits; `end_at` must not precede `start_at`.

---

## Update notification

**`PUT /api/v1/user_notifications/:id.json`**

**Body (JSON)**: partial updates under `user_notification` with the same permitted keys as create.

**Example**

```json
{
  "user_notification": {
    "subject": "Updated reminder",
    "state": "read"
  }
}
```

**Example (`curl`)**

```bash
curl -sS -X PUT 'https://<canvas-host>/api/v1/user_notifications/987.json' \
  -H 'Authorization: Bearer <access_token>' \
  -H 'Content-Type: application/json' \
  -d '{"user_notification":{"subject":"Updated reminder"}}'
```

**Responses**

- **200** — updated record JSON.
- **400** — `{ "errors": ["The specified resource does not exist."] }` if id not found, or validation errors.

---

## Mark notification read

**`DELETE /api/v1/user_notifications/:id/read.json`**

Despite the HTTP method name, this action **marks** the notification as read (`state: 'read'`) and returns an **empty body** with **HTTP 200** (`head :ok`).

**Example**

```http
DELETE /api/v1/user_notifications/987/read.json
Authorization: Bearer <access_token>
```

**Example (`curl`)**

```bash
curl -sS -X DELETE 'https://<canvas-host>/api/v1/user_notifications/987/read.json' \
  -H 'Authorization: Bearer <access_token>'
```

**Note:** If no row exists for `id`, the current implementation calls `update` on `nil` and may error; clients should only call this for known ids.

---

## Delete notification

**`DELETE /api/v1/user_notifications/:id.json`**

Sets `workflow_state` to `'deleted'` and destroys the record, then returns the notification JSON (per controller).

**Example (`curl`)**

```bash
curl -sS -X DELETE 'https://<canvas-host>/api/v1/user_notifications/987.json' \
  -H 'Authorization: Bearer <access_token>'
```

**Responses**

- **200** — JSON body (record as returned before/after destroy per implementation).
- **400** — `{ "errors": ["The specified resource does not exist."] }` if id not found.

---

## Related code

- Controller: `app/controllers/em/user_notifications_controller.rb`
- Model: `app/models/em/user_notification.rb`
- Routes: `config/routes/em.rb`
