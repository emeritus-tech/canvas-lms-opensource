# Custom Canvas extensions (feature baseline)

This repository is a **customised build of [Instructure Canvas](https://github.com/instructure/canvas-lms)**. It adds learner-facing UI layers, optional feature flags, extra HTTP APIs, deployment helpers, and related configuration hooks on top of upstream Canvas.

For **local development** (Docker, env files, compose), see **[local_setup.md](../local_setup.md)**.

### Open source fork: UI, expectations, and upstream baseline

This open-source tree includes **custom CSS, JavaScript, and alternate UI shells** (for example Navigation 1/2, modules chrome, and static assets under `public/`). The features and UI customisations described in this document are **guidelines** for how operators *can* extend Canvas LMS with a customised learner experience—they are a **starting point**, not a complete product guarantee.

**Code and UI may not work as-is** in your environment. Operators should plan to **extend, modify, update, or replace** helpers, views, flags, and assets as their needs, security posture, and Canvas version require.

**Upstream baseline:** This fork is derived from the **Instructure Canvas LMS state as of the 2024-01-31 upstream release** (see the [upstream repository](https://github.com/instructure/canvas-lms) and its tags/releases). Merging newer upstream Canvas, changing Ruby or Node toolchains, or diverging configuration may require additional porting work; that remains the operator’s responsibility.

---

## How operators run this fork

1. **Configuration templates** live under `deploy/config/`. From the app root, run `sh deploy/deploy_init.sh` to copy YAML templates into `config/` (or follow [local_setup.md](../local_setup.md)).
2. **Environment**: copy **`deploy/.deploy.env.example`** to **`.deploy.env.development`** in the repository root and fill in secrets, `SHARED_DIR`, database, Redis, ports, and LTI-related values. The template documents all major variables.
3. **Local Docker stack**: use **`deploy/docker-compose.development.yml`** from the repo root, for example `docker compose -f deploy/docker-compose.development.yml --env-file .deploy.env.development up`. You can copy that Compose file to the repo root if you prefer a shorter `-f` path. Full steps are in [local_setup.md](../local_setup.md).
4. **GrowthBook** (feature flags for navigation, gradebook LTI, modules, and related behavior): set `GB_SDK_KEY` and ensure the GrowthBook API URL matches your deployment (see `app/helpers/new_ui_helper.rb`).
5. **Extension routes** are drawn from `config/routes/em.rb`, included from `config/routes.rb` via `draw(:em)` unless `SKIP_EM_ROUTES` is set (for example when generating API docs).

---

## Navigation 1 (“new course nav”) and Navigation 2

### What they are

- **Navigation 1**: Alternate view paths under `app/navigation_v1_views/` when `new_course_nav_enabled?(course_id)` is true. This shell is oriented around a **Blueprint-style** course chrome (layout and partials that wrap standard Canvas views).
- **Navigation 2**: Alternate paths under `app/navigation_v2_views/` when `navigation_v2_enabled?(context)` is true (slimmer course/account navigation, breadcrumbs, and related partials).

### How the shell is selected

- `ApplicationController#switch_views` prepends the matching view path before rendering. See `app/controllers/application_controller.rb` (`switch_views`).
- **Navigation 2** can apply when:
  - the user is in a **course** context on a path like `/courses/:id/...`, is a **student**, and GrowthBook flags allow Navigation 2 for that course, account, or all courses (`NavigationV2Helper` / `gb_navigation_v2_enabled?`), or
  - `params[:layout] == 'nav_v2'` together with account-nav enrollment rules (`navigation_v2_enabled_via_layout_param_and_course?`).

### GrowthBook (representative flag keys)

Configured via `gb_feature` in `NewUiHelper` (remote endpoint + `GB_SDK_KEY`). Keys referenced in code include:

- `enable_new_course_nav_for_all_roles`, `enable_new_course_nav_for_roles`, `new_nav_course_ids`, `new_nav_account_ids`, `enable_new_nav_for_all_courses`
- `course_home_page`, `hide_learner_dashboard_for_non_students`
- `navigation_v2_course_ids`, `navigation_v2_account_ids`, `enable_navigation_v2_for_all_courses`
- `account_nav_school_logo`, `enable_account_nav_basis_course_enrollments`, `enable_redirect_to_nav_2_dashboard` (see also `Setting` lookups in helpers)

### Proprietary Blueprint UI vs your own assets

The default **Blueprint-based** stylesheet and script URLs are resolved in `app/helpers/new_ui_resources_files.rb`. Any **third-party Blueprint bundle** tied to a specific CDN may be **proprietary or licensed**; do not assume you can redistribute or reuse it outside an agreed license.

**Recommended approach for independent deployments:**

1. Host **your own** CSS, JavaScript, fonts, and images on a CDN or static host you control.
2. Set the Canvas **`new_course_nav_resource_host`** Setting to the **hostname only** (no scheme). `NewUiResourcesFiles#new_course_nav_resource_origin` builds **`http://{host}/...`** for `localhost` / `127.0.0.1` and **`https://{host}/...`** otherwise, then appends the path segments used for Navigation 1/2, modules chrome, assignment overrides, and global overrides (see methods such as `blueprint_css`, `new_course_nav_overrides_css`, `nav_v1_bp_nav_overrides_css`, `nav_v2_bp_nav_css`, `canvas_global_css_overrides`, etc.).
3. Either mirror the **path layout** expected by those helpers on your CDN, **or** change the helper methods in your fork to point at your own paths and filenames.

That way you can ship **fully custom** styling and behavior while still using the same view switching and feature-flag machinery.

### Local static “CDN mirror” under `public/` (no separate asset host)

When **`new_course_nav_resource_host`** is unset, `NewUiResourcesFiles#new_course_nav_resource_host` falls back to **`localhost:3002`**. Browsers then request styles/scripts from `http(s)://localhost:3002/...`, which **does not** hit your Rails app unless you run a second server on that port—so Navigation 2 layouts (`app/navigation_v2_views/layouts/application.html.erb`), partials **`_course_navigation`**, **`_slim_course_navigation`**, and **`_new_modules_nav`** look broken (unstyled nav, 404 on CSS/JS).

This fork ships a **working baseline** by mirroring the **same URL paths** the helpers expect, but as **static files under `public/`** on the Canvas host:

| Helper / usage | URL path (after origin) | File on disk |
|----------------|-------------------------|--------------|
| `new_course_nav_overrides_css` | `/blueprint/new_course_nav_overrides.css` | `public/blueprint/new_course_nav_overrides.css` |
| `nav_v2_bp_nav_overrides_css` | `/bp_modules/nav_v2_bp_nav_overrides.css` | `public/bp_modules/nav_v2_bp_nav_overrides.css` |
| `nav_v2_bp_nav_css` | `/bp_modules/bp-nav.css` | `public/bp_modules/bp-nav.css` |
| `bp_nav_slimversion_css` | `/bp_modules/bp-nav-slimversion.css` | `public/bp_modules/bp-nav-slimversion.css` |
| `new_modules_css` | `/bp_modules/bp-modules.css` | `public/bp_modules/bp-modules.css` |
| `canvas_global_css_overrides` | `/canvas_globals/canvas_global_css_overrides.css` | `public/canvas_globals/canvas_global_css_overrides.css` |
| `nav_v2_bp_nav_overrides_js` | `/bp_modules/js/nav_v2_bp_nav_overrides.js` | `public/bp_modules/js/nav_v2_bp_nav_overrides.js` |
| `canvas_global_js_overrides` | `/canvas_globals/canvas_global_js_overrides.js` | `public/canvas_globals/canvas_global_js_overrides.js` |
| `canvas_account_nav_v2_css` | `/canvas_bp/canvas_account.css` | `public/canvas_bp/canvas_account.css` |
| `canvas_nav_v2_course_cards` | `/canvas_bp/canvas_nav_course_cards.css` | `public/canvas_bp/canvas_nav_course_cards.css` |
| `blueprint_css` (Navigation 1) | `/blueprint/blueprint.min.css` | `public/blueprint/blueprint.min.css` (stub) |
| `account_nav_default_logo_url` | `/nav2/img/logo.png` | Add your PNG (see `public/nav2/img/README.txt`) |

**How to use it**

1. Set the **`new_course_nav_resource_host`** Setting to the **hostname and port of this Canvas app** (hostname only, no `http://`—same as production docs), e.g. `localhost:3000` or `canvas.example.test:443`.
2. **`new_course_nav_resource_origin`** uses **`http`** for `localhost` and `127.0.0.1` so local development without TLS still loads assets (**`app/helpers/new_ui_resources_files.rb`**). Other hosts use **`https`**.
3. Reload a Navigation 2 page; the browser requests e.g. `http://localhost:3000/bp_modules/bp-nav.css`, which Rails serves from **`public/bp_modules/bp-nav.css`**.

**What the baseline CSS covers (non-exhaustive)**

- **Layout shell:** `.new-nav-wrapper`, `.ic-app` / `#wrapper` interaction, `.header_mobile` / `.hd_mb` / mobile hamburger row in `application.html.erb`.
- **Full course nav (`_course_navigation.html.erb`):** `.canvas-bp-nav`, `.nav-v2-wrapper`, `.menu-header`, `.menu`, `.course-nav-v2-upper-ul`, `.course-nav-v2-bottom-ul`, `.menu--item`, `.menu-holder`, `.menu-label`, `.menu-highlight`, `.bar`, `.nav-badge`, `.menu_seperater`, `.school-logo`, `.user-profile-pic`, `.blueprint-icon` spacing, `.mobile-close`, etc.
- **Slim nav (`_slim_course_navigation.html.erb`):** `.nav_v2_for_mobile_slim_nav`, `.menu.slim-version`, `.slim-nav-ul-wrapper`, `.slim-nav-bottom-ul-wrapper`, `.tooltip` / `.tooltip--content`, `.with-tooltip`, `.position---relative` (class name from ERB).
- **New modules (`_new_modules_nav.html.erb`):** `.module_nav_wrapper`, `.navigation`, `.navigation-wrap`, `.toggle-menu`, `.course-outline-btn`, `.side-col`, `.menu-links`, `.accordion`, `.accordion__tab--label`, `.footer_mobile`, and several **utility-style** classes used in the partial (e.g. `.display--flex`, `.para--three`, `.hyperlink`, badge colors).

**Vendored static navigation CSS (full UI)**  

The following files under `public/` are **vendored** copies (or copies with small fixes) from your institution’s Blueprint-style static bundle paths (`NewUiResourcesFiles`), so Navigation 2 / modules render without a separate asset host when `new_course_nav_resource_host` points at this app:

- `public/blueprint/new_course_nav_overrides.css` — Blueprint `@font-face` + nav icon `::before` glyphs; fonts under `public/blueprint/static/fonts/`
- `public/bp_modules/nav_v2_bp_nav_overrides.css` — imports `blueprint-icon-font.min.css`; **SCSS-nested** “Dashboard Menu” / “Account” blocks were **invalid in plain CSS** and replaced with a **small flat subset** so browsers parse the file; remainder matches upstream bundle
- `public/bp_modules/bp-nav.css`, `bp-nav-slimversion.css`, `bp-modules.css`, `blueprint-icon-font.min.css` — same `bp_modules` path layout with optional `?_ver=` query (SCSS removal applied to `bp-nav.css` only where the nested `#menu` / `#account-wrap` block appeared)
- `public/bp_modules/static/fonts/*`, `public/bp_modules/img/profile.svg` — local mirrors so `./static/fonts/` and `./img/` URLs resolve
- `public/canvas_globals/canvas_global_css_overrides.css` — **nested `@media` inside `#chat-container`** was rewritten to valid top-level `@media` rules

To refresh later, replace these files from your own static host (same paths as `NewUiResourcesFiles`) and re-apply the SCSS / `@media` fixes above if upstream still ships invalid CSS.

Replace or extend these files as your design system evolves.

### Extending Navigation 1 and 2: wrappers and custom CSS

Use the following levers together or separately:

| Lever | What to do |
|--------|------------|
| **View path priority** | When Navigation 1 or 2 is active, Rails looks under `app/navigation_v1_views/` or `app/navigation_v2_views/` **before** `app/views/`. Add or override layouts and partials there to inject headers, footers, side rails, or a full wrapper around `yield`. |
| **Match upstream structure** | Copy the path structure you need from existing partials under those trees (for example `layouts/`) and edit in place on your fork so `render`/`render partial:` calls still resolve. |
| **CDN URLs** | Point `new_course_nav_resource_host` at your host, then publish CSS/JS at the paths referenced in `NewUiResourcesFiles`, **or** edit those methods to your URLs (single place to change for many layouts). |
| **Cache busting** | Several URLs append `?_ver=#{js_assets_version}`; bump versioning in your asset pipeline or query string when you deploy static changes. |
| **Who sees the shell** | Adjust `NavigationV2Helper`, `NewUiHelper`, and GrowthBook definitions so rollouts are by account, course list, or global flag—without changing Canvas core controllers for every tweak. |
| **Optional query override** | Where supported, `?layout=nav_v2` can force the Navigation 2 shell for eligible users (see `NavigationV2Helper`)—useful for QA. |

**Typical customization workflow:** enable the shell for a test course via GrowthBook → point `new_course_nav_resource_host` at a staging CDN → iterate on CSS under the paths your helpers expect → add or replace layout partials under `navigation_v2_views` for structural HTML → widen the flag when ready.

### User-facing behavior

- Learners often see the new layouts when flags and enrollment rules match; instructional staff may keep classic Canvas chrome depending on flags.
- Add `?layout=nav_v2` where supported to exercise Navigation 2 for eligible users.

---

## New modules UI (`em_modules`)

**What it is**

- HTML modules experience backed by `Em::ModulesController`, `app/helpers/new_modules_helper.rb`, and shared partials such as `app/views/em_shared_views/_new_modules_nav.html.erb`.

**Routes (web)**

- `GET /courses/:course_id/em_modules` — index  
- `GET /courses/:course_id/em_modules/:id` — show  

**Configuration**

- Course navigation can send “Modules” to `/courses/:id/em_modules` when `new_modules_listing_page_enabled?(course_id)` is true (`NewUiHelper#new_section_tabs`).
- **API-driven modules** (optional): Setting `new_modules_via_apis` = `true` uses HTTP calls to an external course-modules service; set `course_modules_api_host` (and `new_modules_api_timeout` if used).

---

## Programs, account tiles, policies (Navigation 2 account UX)

**Routes**

- `GET /users/:user_id/programs` → `Em::UsersController#programs`
- `GET /courses/:course_id/account` — account tile page
- `GET /courses/:course_id/policies` / `GET /users/:user_id/policies` — policy links

**Usage**

- Linked from Navigation 2 layouts under `app/navigation_v2_views/layouts/` and `app/views/em/users/*.html.erb`.
- **Programs** may call an external LMS API using `lms_apis_host` / `lms_apis_token` (see `NewUiApiHelper`, `Em::UsersController`).

---

## Gradebook LTI and mobile grades link

- `app/helpers/new_gradebook_helper.rb` adjusts tabs and “Grades” when an external gradebook LTI is enabled (GrowthBook + per-course settings such as patterns used by `enabled_gradebook_lti?`, `gradebook_lti_url`).
- Configure the relevant GrowthBook flags and course/account settings as read by those helpers.

---

## Live Sessions redirect

- `GET /courses/:id/live_session` → `CoursesController#live_session` (`config/routes/em.rb`).
- `app/helpers/new_live_session_helper.rb` resolves an external tool (by name and URL pattern). Install a course or account LTI tool matching your deployment; adjust the helper or tool URL if the default pattern does not match your host.

---

## Assignment show (v2)

- `app/helpers/assignment_show_v2_helper.rb` and views under `app/views/em_shared_views/` extend assignment show when feature checks apply. Follow `assignments` controller and views for `assignment_show_v2` usage.

---

## Metadata API (`Em::Metadatum`)

- Key/value metadata on Canvas contexts: Course, Enrollment, Assignment, DiscussionTopic, Quiz, Module, etc. (`app/models/em/metadatum.rb`).
- **HTTP reference:** **[metadata_api.md](metadata_api.md)** — paths, auth, query/body shapes, and `curl` examples for `Em::MetadatumController`.
- Assignments/discussions can load descriptions from external metadata URLs when `load_assignment_and_dt_description_via_api` is `true` (`EmMetadataHelper`).

---

## User notifications (`Em::UserNotification`)

- Per-user notifications for course-specific messages (dashboard / course home).
- **HTTP reference:** **[user_notifications_api.md](user_notifications_api.md)** — list/create/update/read/delete routes and sample payloads for `Em::UserNotificationsController`.
- UI: `app/views/shared/_user_notification.html.erb`, hooks in `courses/show` and dashboard messages.
- Database: migration under `deploy/db/migrate/` for `em_user_notifications` — run migrations on new installs.

---

## Upload proxy

- `POST /api/v1/uploads/proxy` → `Em::UploadProxyController`. See the controller for parameters, auth, and errors.

---

## Dependent services diagnosis

- `GET /diagnose` (and related API alias) → `InfoController#diagnose` → `Canvas::DependentServices.ping` (`lib/canvas/dependent_services.rb`).
- Override defaults via `data/files/dependent_services.json` when present (see `dependent_services.rb`).

---

## Custom password policy

- When Setting **`enable_custom_password_policy`** == `'true'` (`lib/canvas/password_policy.rb`), passwords must meet extra rules (mixed case, digit, symbol set, minimum length).
- Example: `Setting.find_or_initialize_by(name: 'enable_custom_password_policy').update!(value: 'true')` (use your institution’s admin or console practices).

---

## Announcements and message HTML

- `lib/announcement_message.rb` and mail templates under `app/messages/` adjust sanitization, links, and CDN-aware asset behavior. Search `Setting` usage in those files for tunables.

---

## CDN, branding, and file storage (S3 / GCS)

- `lib/canvas/cdn.rb`, `brandable_css`, upload paths, and `Attachment` / `attachment_fu` integration support alternate object storage backends.
- Configure `config/file_store.yml` and environment from `deploy` templates; set bucket and credentials for your cloud provider.

---

## Live Events

- Extensions in `gems/live_events` and periodic job configuration (`config/initializers/periodic_jobs.rb`). Configure Live Events as for standard Canvas.

---

## Mailer behavior

- `app/models/mailer.rb` may redirect or constrain outbound mail in non-production environments. Inspect `Mailer` and related Settings for your stack.

---

## LTI, OAuth, SAML

- Review `lib/lti/oidc.rb`, `lib/canvas/oauth/provider.rb`, and SAML/login controllers for custom-domain and mobile cookie behavior on your fork.

---

## Tabs API and hiding external tools for non-students

- `TabsController` changes hide selected external tools for non-student enrollments when configured (`NewUiHelper#non_student_enrollment?`, `link_names_to_hide_for_non_students`, etc.).
- Set `link_names_to_hide_for_non_students` to a comma-separated list of **English tab labels** to hide for teachers and admins.

---

## API additions (courses / users)

- Additional fields or behaviors may exist in `lib/api/v1/course.rb`, `lib/api/v1/user.rb`. Compare with upstream Canvas or your internal API documentation for exact attributes.

---

## Docker, CI, and Mina deploy

- **Local development:** `deploy/docker-compose.development.yml` plus **`deploy/.deploy.env.example`** → `.deploy.env.development` at the repo root (see [local_setup.md](../local_setup.md)).
- **Production-style image:** `deploy/Dockerfile`, `deploy/nginx.conf.erb`, `deploy/docker-compose.run.yml`, scripts (`deploy_init.sh`, `aws_ecr.sh`, etc.), `config/deploy.rb`, and CI workflows as present on your branch.
- Build example: `docker build -f deploy/Dockerfile ...` (context: repository root).
- Align server paths and env with `config/deploy.rb`; set `repository` to your Git remote.

---

## Maintenance

- Document new fork-only behavior with **Setting names**, **GrowthBook keys**, **routes**, and **environment variables**.
- Keep `config/routes/em.rb` aligned with controllers under `app/controllers/em/`.
