Canvas LMS
======

Canvas is a modern, open-source [LMS](https://en.wikipedia.org/wiki/Learning_management_system)
developed and maintained by [Instructure Inc.](https://www.instructure.com/) It is released under the
AGPLv3 license for use by anyone interested in learning more about or using
learning management systems.

[Please see our main wiki page for more information](http://github.com/instructure/canvas-lms/wiki)

Installation
=======

Detailed instructions for installation and configuration of Canvas are provided
on our wiki..

 * [Quick Start](http://github.com/instructure/canvas-lms/wiki/Quick-Start)
 * [Production Start](http://github.com/instructure/canvas-lms/wiki/Production-Start)

Docker / custom deployment overlay
 * See [local_setup.md](local_setup.md) and the `deploy/` directory (`deploy/docker-compose.development.yml`, `deploy/.deploy.env.example`, `deploy/Dockerfile`, `deploy/deploy_init.sh`).

Customised Instructure Canvas
 * This tree is a **customised version of Instructure Canvas** with extra learner UI, APIs, and deployment tooling. For an overview of those extensions and how to configure them (navigation shells, feature flags, metadata, notifications, and related settings), see **[knowledge_base/feature-baseline.md](knowledge_base/feature-baseline.md)**.

Critical notes (operators)
=======

 * **Custom CSS and UI:** This fork ships alternate layouts, overrides, and static assets (for example under `public/`). Treat them as **examples and integration patterns**, not as drop-in production chrome for every deployment.
 * **You will need to adapt:** Behaviour and styling may **not work as-is** after you change hosts, feature flags, merge upstream Canvas, or upgrade dependencies. Plan to **extend, modify, or replace** code and assets to match your requirements.
 * **Upstream baseline:** The customised code here is based on the **Instructure Canvas LMS release dated 2024-01-31**. Reconciling with newer upstream releases is the operator’s responsibility.
 * **Where to read more:** Full context, feature list, and configuration guidance are in **[knowledge_base/feature-baseline.md](knowledge_base/feature-baseline.md)**; Docker and env setup are in **[local_setup.md](local_setup.md)**.
