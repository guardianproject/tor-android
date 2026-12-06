#!/usr/bin/env bash
set -euo pipefail

# This script centralizes all container image tag resolution logic that was
# previously split across multiple .gitlab-ci.yml templates. The CI does not use
# rules:changes for Containerfile; resolve-image computes
# SHOULD_BUILD/SHOULD_PUSH at runtime.
#
# This is where you will find the answer to why a specific image tag is pulled
# in your job, why did (or did not) we build/push an image, and which pipeline
# context triggered this path.
#
# This is done by setting these variables, which then are used in the .gitlab-ci.yml:
# IMAGE_TAG      (which container tag all jobs should pull)
# IMAGE_REF      (fully-qualified container image reference)
# SHOULD_BUILD   (whether we should build a container image in this pipeline)
# SHOULD_PUSH    (whether a built container image should be pushed to the registry)
#
# The environment file that is consumed by jobs to set the above variables
OUT='image.env'

# Fall back to :main by default
DEFAULT_IMAGE_TAG="${DEFAULT_IMAGE_TAG:-main}"

die() {
  echo "ERROR: $*" >&2
  exit 1
}

# Compute "did Containerfile change?"
#
# Modes:
#   required: fail if we cannot determine a diff base SHA (strict mode)
#   optional: return "unknown" if we cannot determine a diff base SHA
containerfile_changed_strict() {
  local mode="${1:-required}"

  [[ -n "${CI_COMMIT_SHA:-}" ]] || die "CI_COMMIT_SHA is not set"

  local base_sha=""
  if [[ "${CI_PIPELINE_SOURCE:-}" == "merge_request_event" && -n "${CI_MERGE_REQUEST_DIFF_BASE_SHA:-}" ]]; then
    base_sha="$CI_MERGE_REQUEST_DIFF_BASE_SHA"
  elif [[ -n "${CI_COMMIT_BEFORE_SHA:-}" && "${CI_COMMIT_BEFORE_SHA:-}" != "0000000000000000000000000000000000000000" ]]; then
    base_sha="$CI_COMMIT_BEFORE_SHA"
  fi

  if [[ -z "$base_sha" ]]; then
    if [[ "$mode" == "optional" ]]; then
      echo "unknown"
      return 0
    fi
    die "Cannot determine diff base SHA (no MR base and no CI_COMMIT_BEFORE_SHA). Refusing to guess in strict mode."
  fi

  # Ensure both commits exist locally. Shallow clones often lack the base SHA.
  if ! git cat-file -e "$base_sha^{commit}" 2>/dev/null; then
    echo "Base commit $base_sha not present locally; attempting to fetch it..."
    git fetch --no-tags origin "$base_sha" || die "Failed to fetch base commit $base_sha"
  fi

  git cat-file -e "$base_sha^{commit}" 2>/dev/null || die "Base commit $base_sha still not present after fetch"
  git cat-file -e "${CI_COMMIT_SHA}^{commit}" 2>/dev/null || die "Head commit $CI_COMMIT_SHA not present locally"

  if git diff --name-only "$base_sha" "$CI_COMMIT_SHA" -- Containerfile | grep -q '^Containerfile$'; then
    echo "true"
  else
    echo "false"
  fi
}

# Default values
containerfile_changed="unknown"
image_tag="$DEFAULT_IMAGE_TAG"
image_tag_reason="fallback-main"
should_build="false"
should_push="false"

# Convenience flags (used to decide whether a diff base is required)
is_mr="false"; [[ "${CI_PIPELINE_SOURCE:-}" == "merge_request_event" ]] && is_mr="true"
is_branch_pipeline="false"; [[ -n "${CI_COMMIT_BRANCH:-}" ]] && is_branch_pipeline="true"
is_default_branch="false"; [[ -n "${CI_COMMIT_BRANCH:-}" && "${CI_COMMIT_BRANCH:-}" == "${CI_DEFAULT_BRANCH:-}" ]] && is_default_branch="true"
is_tpo_root="false"; [[ "${CI_PROJECT_ROOT_NAMESPACE:-}" == "tpo" ]] && is_tpo_root="true"
is_fork="false"; [[ -n "${CI_PROJECT_NAMESPACE:-}" && "${CI_PROJECT_NAMESPACE:-}" != "tpo" ]] && is_fork="true"

# Policies

# In the case where we are in a git tag pipeline: build and push :$CI_COMMIT_TAG
if [[ -n "${CI_COMMIT_TAG:-}" ]]; then
  image_tag="$CI_COMMIT_TAG"
  image_tag_reason="tag"
  should_build="true"
  should_push="true"
  containerfile_changed="n/a"

# In the case where we are in a Default branch pipeline, and if Containerfile changed, then build/push :main; else pull :main
elif [[ "$is_default_branch" == "true" ]]; then
  containerfile_changed="$(containerfile_changed_strict required)"
  image_tag="main"
  image_tag_reason="main-branch"

  if [[ "$containerfile_changed" == "true" ]]; then
    should_build="true"
    should_push="true"
  fi

# In the case where this is a MR in target project (tpo root), if Containerfile changed, build/push :mr-$slug; else pull :main
elif [[ "$is_mr" == "true" && "$is_tpo_root" == "true" ]]; then
  containerfile_changed="$(containerfile_changed_strict required)"
  if [[ "$containerfile_changed" == "true" ]]; then
    image_tag="mr-${CI_COMMIT_REF_SLUG}"
    image_tag_reason="mr-merged-result-target-with-change"
    should_build="true"
    should_push="true"
  else
    image_tag="main"
    image_tag_reason="mr-target-no-containerfile-change"
  fi

# We are in a branch pipeline in main project (non-default branch): if Containerfile changed, build/push :$slug; else pull :main
elif [[ "$is_branch_pipeline" == "true" && "$is_tpo_root" == "true" ]]; then
  containerfile_changed="$(containerfile_changed_strict required)"
  if [[ "$containerfile_changed" == "true" ]]; then
    image_tag="${CI_COMMIT_REF_SLUG}"
    image_tag_reason="branch-in-main-project-with-change"
    should_build="true"
    should_push="true"
  else
    image_tag="main"
    image_tag_reason="branch-in-main-project-no-containerfile-change"
    # These should be redundant, but explicitly setting these intentionally
    should_build="false"
    should_push="false"
  fi

# This is a MR from fork: if Containerfile changed, build/push :$slug (fork registry); else pull :main (canonical registry)
elif [[ "$is_mr" == "true" && "$is_fork" == "true" ]]; then
  containerfile_changed="$(containerfile_changed_strict required)"
  if [[ "$containerfile_changed" == "true" ]]; then
    image_tag="${CI_COMMIT_REF_SLUG}"
    image_tag_reason="mr-in-fork-with-change"
    should_build="true"
    should_push="true"
  else
    image_tag="main"
    image_tag_reason="mr-in-fork-no-containerfile-change"
  fi

# Every other case: (detached HEAD, unusual pipeline sources)
# Fall back to :main and do not attempt to diff.
else
  containerfile_changed="n/a"
  image_tag="$DEFAULT_IMAGE_TAG"
  image_tag_reason="fallback-main-non-branch"
  should_build="false"
  should_push="false"
fi

# Determine where to pull the image from:
# - In forks, fallback :main should come from the canonical project registry.
# - When we are building/pushing (e.g., fork Containerfile change), we use the fork registry.
image_repo="${CI_REGISTRY_IMAGE}"

if [[ "$is_fork" == "true" ]]; then
  if [[ "${should_build}" != "true" && "${image_tag}" == "main" ]]; then
    [[ -n "${CANONICAL_IMAGE_REPO:-}" ]] || die "CANONICAL_IMAGE_REPO is not set (required for fork fallback to :main)"
    image_repo="${CANONICAL_IMAGE_REPO}"
  fi
fi

# Set the final image reference
image_ref="${image_repo}:${image_tag}"

# Output information into the job log, to aid debugging
echo "---- resolved image context information ----"
echo "project_path=${CI_PROJECT_PATH:-}"
echo "project_namespace=${CI_PROJECT_NAMESPACE:-} root_namespace=${CI_PROJECT_ROOT_NAMESPACE:-}"
echo "pipeline_source=${CI_PIPELINE_SOURCE:-} is_mr=${is_mr} is_tag=$([[ -n "${CI_COMMIT_TAG:-}" ]] && echo true || echo false)"
echo "commit_branch=${CI_COMMIT_BRANCH:-} default_branch=${CI_DEFAULT_BRANCH:-} is_default_branch=${is_default_branch}"
echo "commit_tag=${CI_COMMIT_TAG:-} ref_slug=${CI_COMMIT_REF_SLUG:-}"
echo "is_fork=${is_fork} is_tpo_root=${is_tpo_root}"
echo "containerfile_changed=${containerfile_changed}"
echo "Using image_repo=${image_repo} image_tag=${image_tag} => IMAGE_REF=${image_ref}"
echo "decision: image_tag=${image_tag} reason=${image_tag_reason} should_build=${should_build} should_push=${should_push}"
echo "--------------------------------"

# Emit the values into the environment file, to be consumed by the gitlab CI jobs
{
  echo "IMAGE_TAG=$image_tag"
  echo "IMAGE_REF=$image_ref"
  echo "IMAGE_TAG_REASON=$image_tag_reason"
  echo "CONTAINERFILE_CHANGED=$containerfile_changed"
  echo "SHOULD_BUILD=$should_build"
  echo "SHOULD_PUSH=$should_push"
} > "$OUT"

echo "Resolved image configuration:"
cat "$OUT"
