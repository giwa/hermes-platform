#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="${REPO_DIR:-$(pwd -P)}"
LEARNED_SKILLS_PATH="${LEARNED_SKILLS_PATH:-skills/learned}"
PR_BASE_BRANCH="${PR_BASE_BRANCH:-main}"
CHECK_INTERVAL_SECONDS="${CHECK_INTERVAL_SECONDS:-1800}"
GIT_AUTHOR_NAME="${GIT_AUTHOR_NAME:-Hermes Skill Bot}"
GIT_AUTHOR_EMAIL="${GIT_AUTHOR_EMAIL:-hermes-skill-bot@example.com}"
PR_BRANCH_PREFIX="${PR_BRANCH_PREFIX:-hermes/learned-skills}"
PR_BODY_TEMPLATE="${PR_BODY_TEMPLATE:-/opt/hermes/pr_body_template.md}"

log() {
	printf "%s\n" "$*"
}

require_pr_credentials() {
	if [ "${DRY_RUN:-false}" = "true" ]; then
		return 0
	fi
	if [ -z "${GH_TOKEN:-}" ]; then
		log "GH_TOKEN is required when DRY_RUN is not true."
		return 1
	fi
}

find_open_learned_pr() {
	gh pr list \
		--state open \
		--base "$PR_BASE_BRANCH" \
		--json title,url \
		--jq '.[] | select(.title | startswith("Update Hermes learned skills")) | .url' |
		head -n 1
}

render_pr_body() {
	local changed_files="$1"
	if [ -f "$PR_BODY_TEMPLATE" ]; then
		while IFS= read -r line; do
			if [ "$line" = "{{CHANGED_FILES}}" ]; then
				printf "%s\n" "$changed_files"
			else
				printf "%s\n" "$line"
			fi
		done <"$PR_BODY_TEMPLATE"
	else
		printf "Hermes updated learned skills.\n\nChanged files:\n\n%s\n" "$changed_files"
	fi
}

run_once() {
	cd "$REPO_DIR"

	git config user.name "$GIT_AUTHOR_NAME"
	git config user.email "$GIT_AUTHOR_EMAIL"

	if [ "${DRY_RUN:-false}" != "true" ]; then
		git fetch origin "$PR_BASE_BRANCH"
	fi

	git add "$LEARNED_SKILLS_PATH"

	if git diff --cached --quiet; then
		log "No learned skill changes."
		return 0
	fi

	log "Detected learned skill changes."
	local changed_files
	changed_files="$(git diff --cached --name-only)"
	local ts
	ts="$(date +%Y%m%d-%H%M%S)"
	local branch
	branch="${PR_BRANCH_PREFIX}-${ts}"

	if [ "${DRY_RUN:-false}" = "true" ]; then
		log "DRY_RUN=true; would create branch $branch from $PR_BASE_BRANCH."
		log "$changed_files"
		return 0
	fi

	require_pr_credentials

	local existing_pr
	existing_pr="$(find_open_learned_pr || true)"
	if [ -n "$existing_pr" ]; then
		log "Open learned-skill PR already exists: $existing_pr"
		log "Skipping new PR creation to avoid duplicates."
		return 0
	fi

	git checkout -b "$branch"
	git commit -m "Update Hermes learned skills"
	git push origin "$branch"

	local body_file
	body_file="$(mktemp)"
	render_pr_body "$changed_files" >"$body_file"

	gh pr create \
		--base "$PR_BASE_BRANCH" \
		--head "$branch" \
		--title "Update Hermes learned skills (${ts})" \
		--body-file "$body_file"

	rm -f "$body_file"
	git checkout "$PR_BASE_BRANCH"
}

main() {
	while true; do
		run_once
		if [ "${RUN_ONCE:-false}" = "true" ]; then
			break
		fi
		sleep "$CHECK_INTERVAL_SECONDS"
	done
}

main "$@"
