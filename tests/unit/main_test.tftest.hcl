# Unit Tests for tf-atom-ecr-repository-aws
#
# These tests use a mock AWS provider — no real AWS calls are made.
# Run with:      terraform test -test-directory=tests/unit
# Run verbose:   terraform test -test-directory=tests/unit -verbose
# Run specific:  terraform test -test-directory=tests/unit -run "creates_when_enabled"
#
# Assertions target plan-KNOWN values only (the tf-label `id` string,
# resource count, input pass-throughs). Computed attributes such as arn /
# repository_url are unknown under a mock provider and are NOT asserted on
# when the repository is created.

mock_provider "aws" {}

variables {
  # tf-label (null-label) identity — default label_order is
  # [namespace, environment, stage, name, attributes], so id == "eg-test-thing"
  namespace = "eg"
  stage     = "test"
  name      = "thing"

  # module's own inputs (valid sample values)
  image_tag_mutability = "IMMUTABLE"
  scan_on_push         = true
  force_delete         = false
}

# ---------------------------------------------------------------------------
# Test: module creates the ECR repository when enabled (the default)
# ---------------------------------------------------------------------------
run "creates_when_enabled" {
  command = plan

  assert {
    condition     = length(aws_ecr_repository.this) == 1
    error_message = "Expected exactly one aws_ecr_repository when the module is enabled."
  }

  assert {
    condition     = aws_ecr_repository.this[0].name == "eg-test-thing"
    error_message = "Repository name must equal the tf-label id 'eg-test-thing'."
  }

  assert {
    condition     = aws_ecr_repository.this[0].image_tag_mutability == "IMMUTABLE"
    error_message = "image_tag_mutability must be passed through to the repository."
  }

  assert {
    condition     = output.enabled == true
    error_message = "The 'enabled' output must be true when the module is enabled."
  }
}

# ---------------------------------------------------------------------------
# Test: scan_on_push is passed through to the scanning configuration
# ---------------------------------------------------------------------------
run "scan_on_push_passthrough" {
  command = plan

  variables {
    scan_on_push = true
  }

  assert {
    condition     = aws_ecr_repository.this[0].image_scanning_configuration[0].scan_on_push == true
    error_message = "scan_on_push must be wired into image_scanning_configuration."
  }
}

# ---------------------------------------------------------------------------
# Test: disabling the module creates nothing and nulls the outputs
# ---------------------------------------------------------------------------
run "disabled_creates_nothing" {
  command = plan

  variables {
    enabled = false
  }

  assert {
    condition     = length(aws_ecr_repository.this) == 0
    error_message = "No repository must be created when enabled = false."
  }

  assert {
    condition     = output.arn == null
    error_message = "The 'arn' output must be null when the module is disabled."
  }

  assert {
    condition     = output.repository_url == null
    error_message = "The 'repository_url' output must be null when the module is disabled."
  }
}
