#!/usr/bin/env python3
import sys
from pathlib import Path


REQUIRED_TEXT_BY_FILE = {
    "docs/archive/features-demo-v1/demo-field-task-differentiation-v1.md": [
        "Demo Field Task Differentiation V1",
        "资源处理与外勤任务差异第一包",
        "DemoFieldTaskDifferentiationFormatter",
        "demo_field_task_differentiation_check.gd",
    ],
    "docs/archive/features-demo-v1/demo-playable-content-substance-v1.md": [
        "资源处理与外勤任务差异第一包",
        "DemoFieldTaskDifferentiationFormatter",
        "不新增第 13 区域",
    ],
    "legacy/client-demo/scripts/systems/demo_field_task_differentiation_formatter.gd": [
        "class_name DemoFieldTaskDifferentiationFormatter",
        "FIELD_TASK_CONFIRMED_FLAG",
        "format_gather_result_line",
        "format_device_status_line",
        "format_outfitting_prompt_line",
    ],
    "legacy/client-demo/scripts/systems/field_outfitting_runtime.gd": [
        "can_confirm_field_task_differentiation",
        "mark_field_task_differentiation_confirmed",
        "is_field_task_differentiation_confirmed",
    ],
    "legacy/client-demo/scripts/systems/gather_system.gd": [
        "DemoFieldTaskDifferentiationFormatter.format_gather_result_line",
        "DemoFieldTaskDifferentiationFormatter.format_sample_result_line",
        "field_task_differentiation_confirmed",
    ],
    "legacy/client-demo/scripts/systems/processing_system.gd": [
        "DemoFieldTaskDifferentiationFormatter.format_result_feedback_line",
        "DemoFieldTaskDifferentiationFormatter.should_show_result_line",
        "\"field_task\"",
    ],
    "legacy/client-demo/scripts/ui/hud_status_presenter.gd": [
        "DemoFieldTaskDifferentiationFormatter.format_hud_summary",
    ],
    "legacy/client-demo/scripts/ui/hud_device_panel_presenter.gd": [
        "DemoFieldTaskDifferentiationFormatter.format_device_status_line",
    ],
    "legacy/client-demo/scripts/ui/interaction_prompt_formatter.gd": [
        "DemoFieldTaskDifferentiationFormatter.format_object_task_line",
        "DemoFieldTaskDifferentiationFormatter.format_outfitting_prompt_line",
        "FieldOutfittingRuntime.can_confirm_field_task_differentiation",
    ],
    "legacy/client-demo/scripts/ui/processing_interaction_prompt_formatter.gd": [
        "DemoFieldTaskDifferentiationFormatter.format_processing_prompt_line",
        "DemoFieldTaskDifferentiationFormatter.format_processing_log_line",
    ],
    "legacy/client-demo/scripts/ui/hud_log_presenter.gd": [
        "\"任务差异\"",
        "\"show_field_task\"",
    ],
    "legacy/client-demo/scripts/checks/demo_field_task_differentiation_check.gd": [
        "Demo field task differentiation checks passed.",
        "_check_gather_feedback_and_object_prompt",
        "_check_device_panel_and_processing_feedback",
        "_check_outfitting_confirmation_and_roundtrip",
    ],
    "legacy/checks-2d/check-client.sh": [
        "check-client-demo-field-task-differentiation.py",
        "demo_field_task_differentiation_check.gd",
    ],
    "legacy/checks-2d/check-client.ps1": [
        "check-client-demo-field-task-differentiation.ps1",
    ],
    "legacy/checks-2d/check-client-flow.ps1": [
        "demo_field_task_differentiation_check.gd",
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
                errors.append(
                    f"{relative_path}: missing demo field task differentiation text '{required_text}'"
                )

    if errors:
        for error in errors:
            print(error, file=sys.stderr)
        return 1

    print("Client demo field task differentiation checks passed.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
