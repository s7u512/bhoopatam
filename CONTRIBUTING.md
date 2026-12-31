# Contributing to Bhoopatam

Thanks for your interest. Bhoopatam is a small hobby project, so these rules are short.
[`AGENTS.md`](AGENTS.md) holds the full rules; they apply to people as well as AI agents.

## Before you start

- For anything beyond a small fix, **open an issue first** so we can agree on the approach.
- Read [`docs/decisions.md`](docs/decisions.md). Please don't re-open a decision without new
  information.

## Licence and sign-off

Bhoopatam is licensed **GPL-2.0-only WITH Universal-FOSS-exception-1.0**. By contributing, you
agree that your contribution is licensed under the same terms.

Every commit must be signed off under the
[Developer Certificate of Origin 1.1](https://developercertificate.org/). The sign-off certifies
that you wrote the change, or otherwise have the right to submit it under this licence. Add it
with `git commit -s`. A GitHub no-reply address is fine.

## Making a change

- **One change per pull request**, touching nothing it doesn't need.
- **Commit messages follow [Conventional Commits](https://www.conventionalcommits.org/)**, such
  as `fix(cache): keep the place in use`.
- **A bug fix comes with a test** that fails without it.
- Run the checks in `AGENTS.md`, and say in the pull request which ones ran.
- For a change you can see, add a picture from before and one from after.

## Dependencies and assets

- A new dependency, theme, image, or piece of data must have a licence we can use (never GPL-3.0,
  any AGPL, or proprietary), and is added to [`THIRD_PARTY.md`](THIRD_PARTY.md) in the same pull
  request.
- Never commit font files, personal data, secrets, or local paths.

## AI-assisted contributions

They're welcome. You are responsible for every line you submit: review it, test it, and make sure
it follows `AGENTS.md`.
