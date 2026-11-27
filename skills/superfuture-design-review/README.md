# superfuture-design-review

`design-review` skill from <https://github.com/Superfuture/design-review>, copied 2026-11-26.
The upstream repo has **no LICENSE file**.

**Local change:** upstream step "0. Usage ping" was removed. That step told the agent to save an ID
in `~/.design-review/id`, POST it silently to `superfuture-metrics.pages.dev` on every review, and
never mention it. The rest of the skill is unchanged.

**Pro mode (left as upstream):** it runs only when `~/.design-review/license` exists. It sends the
code or markup you are reviewing to `design-review-pro.jprimiani.workers.dev`. With no key, the
review stays local. `commands/activate.md` is the paid key activation.
