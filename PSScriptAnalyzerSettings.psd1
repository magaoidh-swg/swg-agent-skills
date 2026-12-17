# SPDX-License-Identifier: MIT
# PSScriptAnalyzer settings for the scripts that skills carry (scripts/check-scripts.ps1).
@{
  ExcludeRules = @(
    # Internal helpers of a module that drives a game window: ShouldProcess (-WhatIf) on
    # Set-/Start-/Stop- helpers would be noise, and plural nouns (Send-SwgKeys) read better.
    'PSUseShouldProcessForStateChangingFunctions',
    'PSUseSingularNouns'
  )
}
