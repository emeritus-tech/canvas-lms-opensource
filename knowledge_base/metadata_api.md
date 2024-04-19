# Metadata API (`Em::MetadatumController`)

JSON API v1 routes are defined in `config/routes/em.rb` (inside `ApiRouteSet::V1`). Base path:

```text
/api/v1/metadata
```

Canvas applies a **JSON format** constraint on these routes; callers typically use the `.json` suffix or `Accept: application/json`.

## Authentication and authorization

- **`require_user`**: caller must be logged in or use a valid API token (same patterns as other Canvas API v1 endpoints: session cookie or `Authorization: Bearer <token>`).
- **`authorized_action(@domain_root_account, @current_user, :manage_account_settings)`** on all actions: the current user must be allowed to **manage account settings** on the domain root account.
- **Domain metadata** (`context_type` = `Domain`): for `create`, `update`, and `destroy`, the user must also pass **`can_do(@domain_root_account, @current_user, :manage_internal_settings)`** or the request is rejected as unauthorized.

## Supported `context_type` values

From `Em::Metadatum::SUPPORTED_CONTEXT_TYPES`:

`Course`, `Enrollment`, `Account`, `User`, `Assignment`, `Quiz`, `DiscussionTopic`, `Module`, `Domain`, `ModuleItem`, `AssignmentGroup`, `QuizQuestion`, `Rubric`

`create` / `update` reject unknown `context_type` or missing `context_type` / `context_id` with **400**.

---

## List metadata

**`GET /api/v1/metadata.json`**

Returns a **paginated** list of `Em::Metadatum` rows. Optional **query parameters** (any combination that the controller supports):

| Parameter         | Description |
|-------------------|-------------|
| `context_type`    | Filter by context class name. |
| `context_id`      | Filter by context id (string; `https://` is stripped on write for some flows—list filters use stored value). |
| `metadata_key`    | JSON metadata key to match. |
| `metadata_value`  | Value for that key (`metadata ->> key = value`). |

**Example**

```http
GET /api/v1/metadata.json?context_type=User&context_id=42
Authorization: Bearer <access_token>
```

**Example (filter by metadata key/value)**

```http
GET /api/v1/metadata.json?context_type=User&context_id=42&metadata_key=notifications&metadata_value=enabled
Authorization: Bearer <access_token>
```

**Success (shape)**

Paginated JSON; each item includes `context_type`, `context_id`, and `metadata` (object). Invalid filter parameters may yield **400** with `error` / `details`.

---

## Create metadata

**`POST /api/v1/metadata.json`**

Creates a row or **merges** into an existing row for the same `context_type` + `context_id`.

**Body (JSON)**

```json
{
  "context_type": "Course",
  "context_id": "123",
  "metadata": {
    "theme": "dark",
    "notifications": "enabled"
  }
}
```

**Example (`curl`)**

```bash
curl -sS -X POST 'https://<canvas-host>/api/v1/metadata.json' \
  -H 'Authorization: Bearer <access_token>' \
  -H 'Content-Type: application/json' \
  -d '{"context_type":"Course","context_id":"123","metadata":{"theme":"dark"}}'
```

**Responses**

- **200** — JSON body is the metadatum payload (no root `data` wrapper in the rendered JSON; see controller `as_json`).
- **400** — validation or bad params (`error` message).
- Unauthorized if account settings permission (or Domain + internal settings) is missing.

---

## Update metadata

**`PUT /api/v1/metadata.json`**

Same contract as **create**: upserts by `context_type` + `context_id` and merges `metadata`. Semantically this is an update.

**Body (JSON)**

```json
{
  "context_type": "Course",
  "context_id": "123",
  "metadata": {
    "theme": "light",
    "notifications": "disabled"
  }
}
```

**Example (`curl`)**

```bash
curl -sS -X PUT 'https://<canvas-host>/api/v1/metadata.json' \
  -H 'Authorization: Bearer <access_token>' \
  -H 'Content-Type: application/json' \
  -d '{"context_type":"Course","context_id":"123","metadata":{"theme":"light"}}'
```

**Responses**

Same style as create: **200** / **400** / unauthorized.

---

## Delete metadata

**`DELETE /api/v1/metadata.json`**

Deletes the metadatum for the given context. Parameters are supplied as **query string** (or form params); Rails does not require a body.

**Query parameters**

| Parameter       | Required | Description        |
|-----------------|----------|--------------------|
| `context_type`  | Yes      | Context type name. |
| `context_id`    | Yes      | Context id.        |

**Example**

```http
DELETE /api/v1/metadata.json?context_type=Course&context_id=123
Authorization: Bearer <access_token>
```

**Example (`curl`)**

```bash
curl -sS -X DELETE 'https://<canvas-host>/api/v1/metadata.json?context_type=Course&context_id=123' \
  -H 'Authorization: Bearer <access_token>'
```

**Success**

```json
{ "message": "Metadata deleted successfully" }
```

**400** if the record cannot be found or parameters are wrong.

---

## Notes

- The **`show`** action is commented out in the controller; there is **no** dedicated GET-one route.
- Implementation details: `app/controllers/em/metadatum_controller.rb`, model `app/models/em/metadatum.rb`.
