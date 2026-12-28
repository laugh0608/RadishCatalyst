#!/usr/bin/env python3
import sys
from pathlib import Path


REQUIRED_TEXT_BY_FILE = {
    "docs/archive/features-demo-v1/demo-playable-experience-coherence-v1.md": [
        "Demo Playable Experience Coherence V1",
        "整段体验连贯性",
        "不新增资源、配方、区域、任务链、完整背包或完整装备栏",
    ],
    "legacy/client-demo/scripts/save/development_baseline_catalog.gd": [
        "baseline.s22_demo_completion_outpost_review",
        "S22 Demo 完成后前哨整理",
    ],
    "legacy/client-demo/scripts/save/development_baseline_builder.gd": [
        "baseline.s22_demo_completion_outpost_review",
        "DevelopmentBaselineDemoCompletionState.apply",
    ],
    "legacy/client-demo/scripts/save/development_baseline_demo_completion_state.gd": [
        "class_name DevelopmentBaselineDemoCompletionState",
        "_apply_demo_quest_state",
        "DemoFieldLoopPayoffFormatter.mark_payoff_confirmed",
    ],
    "legacy/client-demo/scripts/checks/demo_playable_experience_coherence_check.gd": [
        "Demo playable experience coherence checks passed.",
        "_check_new_game_checkpoint",
        "_check_outer_ring_checkpoint",
        "_check_core_entry_checkpoint",
        "_check_completed_outpost_review_checkpoint",
        "_check_completed_review_save_roundtrip",
    ],
    "legacy/checks-2d/check-client.sh": [
        "check-client-demo-playable-experience-coherence.py",
        "demo_playable_experience_coherence_check.gd",
    ],
    "legacy/checks-2d/check-client.ps1": [
        "check-client-demo-playable-experience-coherence.ps1",
    ],
    "legacy/checks-2d/check-client-flow.ps1": [
        "demo_playable_experience_coherence_check.gd",
    ],
}


def main() -> int:
    repo_root = Path(sys.argv[1]).resolve() if len(sys.argv) > 1 else Path(__file__).resolve().parents[2]
    errors: list[str] = []

    for relative_path, required_texts in REQUIRED_TEXT_BY_FILE.items():
        path = repo_root / relative_path
        if not path.is_file():
            errors.append(f"{relative_path}: missing file")
            continue
        content = path.read_text(encoding="utf-8")
        for required_text in required_texts:
            if required_text not in content:
                errors.append(f"{relative_path}: missing demo playable experience coherence text '{required_text}'")

    if errors:
        for error in errors:
            print(error, file=sys.stderr)
        return 1

    print("Client demo playable experience coherence checks passed.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
