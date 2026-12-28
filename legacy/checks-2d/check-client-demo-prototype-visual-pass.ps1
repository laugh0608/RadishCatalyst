[CmdletBinding()]
param(
    [string]$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot "../..")).Path
)

$ErrorActionPreference = "Stop"

$requiredTextByFile = @{
    "docs/archive/features-demo-v1/demo-prototype-visual-pass-v1.md" = @(
        "Demo Prototype Visual Pass V1",
        "原型视觉呈现",
        "PrototypeVisualPriorityLayer",
        "demo_prototype_visual_pass_check.gd",
        "不新增资源、配方、区域、任务链、敌人类型、完整背包或完整装备栏"
    )
    "legacy/client-demo/scripts/systems/prototype_visual_priority_profile.gd" = @(
        "class_name PrototypeVisualPriorityProfile",
        "REGION_PROFILES",
        "STATE_PROFILES",
        "STATE_CORE_WRITE_BLOCKED",
        "make_cue_name"
    )
    "legacy/client-demo/scripts/map/prototype_visual_priority_layer.gd" = @(
        "class_name PrototypeVisualPriorityLayer",
        "apply_profile",
        "get_generated_cue_count",
        "PrototypeVisualPriorityProfile.get_region_ids"
    )
    "legacy/client-demo/scripts/map/current_objective_guidance_layer.gd" = @(
        "class_name CurrentObjectiveGuidanceLayer",
        "CurrentObjectiveTargetHalo",
        "CurrentObjectiveOffTargetLabel",
        "is_target_guidance_visible",
        "_resolve_current_target",
        "get_current_target_node",
        "FOCUS_READABILITY_SHAPES",
        "focus_readability.local_workface_frame",
        "focus_readability.startup_repair_port",
        "DEMO_STABILIZATION_CORE_TARGET"
    )
    "legacy/client-demo/scripts/map/demo_industrial_base_visual_layer.gd" = @(
        "get_playable_space_shape_count",
        "space.walkway.core_to_reactor",
        "space.device_zone.basic_reactor",
        "space.player_start.staging_pad"
    )
    "legacy/client-demo/scripts/map/demo_base_startup_presentation_layer.gd" = @(
        "class_name DemoBaseStartupPresentationLayer",
        "startup_presentation.opaque_scene_backdrop",
        "startup_presentation.hangar_floor",
        "startup_presentation.diegetic_repair_port",
        "startup_presentation.core_reactor_housing",
        "startup_presentation.perimeter_industrial_assets",
        "startup_presentation.player_repair_action",
        "startup_presentation.damaged_core_equipment",
        "startup_presentation.actual_player_core_facing",
        "startup_presentation.single_repair_pose_asset",
        "startup_presentation.high_priority_floor_material",
        "startup_presentation.close_repair_feedback",
        "startup_presentation.short_repair_tool_feedback",
        "startup_presentation.core_status_chip_deemphasized",
        "startup_presentation.right_background_linework_muted",
        "refresh_startup_state"
    )
    "legacy/client-demo/scripts/actors/player_controller.gd" = @(
        "get_visual_part_count",
        "suit.body_mass",
        "suit.helmet",
        "suit.visor",
        "suit.backpack",
        "tool.forward_arm",
        "tool.cutter_tip"
    )
    "legacy/client-demo/scripts/actors/prototype_enemy.gd" = @(
        "get_silhouette_profile",
        "enemy_shape.pressure_core",
        "enemy_shape.threat_eye",
        "_draw_polluted_silhouette",
        "_draw_elite_silhouette"
    )
    "legacy/client-demo/scenes/maps/VerticalSliceMap.tscn" = @(
        "res://scripts/map/prototype_visual_priority_layer.gd",
        "PrototypeVisualPriorityLayer",
        "res://scripts/map/current_objective_guidance_layer.gd",
        "CurrentObjectiveGuidanceLayer",
        "res://scripts/map/demo_base_startup_presentation_layer.gd",
        "DemoBaseStartupPresentationLayer"
    )
    "legacy/client-demo/scripts/interaction/prototype_interactable.gd" = @(
        "set_visual_priority_state",
        "set_missing_prerequisite_visual",
        "set_danger_active_visual",
        "set_device_busy_visual",
        "set_core_write_blocked_visual",
        "get_semantic_silhouette_id",
        "SemanticSilhouette.draw"
    )
    "legacy/client-demo/scripts/interaction/prototype_interactable_semantic_silhouette.gd" = @(
        "class_name PrototypeInteractableSemanticSilhouette",
        "SILHOUETTE_CORE_WRITE_DEVICE",
        "semantic.crystal_collector.output_tray",
        "_draw_core_write_device_silhouette"
    )
    "legacy/client-demo/scripts/map/interactable_visual_refresher.gd" = @(
        "_apply_visual_priority_state",
        "_is_build_prerequisite_blocked",
        "_is_processing_busy",
        "_is_danger_active",
        "_is_core_write_blocked"
    )
    "legacy/client-demo/scripts/checks/demo_prototype_visual_pass_check.gd" = @(
        "Demo prototype visual pass checks passed.",
        "_check_visual_priority_profile_coverage",
        "_check_scene_visual_priority_layer",
        "_check_current_objective_guidance_layer",
        "post-restore storage build guidance",
        "pollution filter processing guidance",
        "core write local guidance",
        "startup presentation covers old debug map blocks",
        "startup current objective does not draw a cross-screen route",
        "startup presentation fills empty space with low-priority industrial assets",
        "first industrial path uses local focus readability mode",
        "_check_scene_visual_layer_focus_visibility",
        "_check_playable_space_and_actor_silhouettes",
        "_check_key_object_semantic_silhouettes",
        "_check_visual_state_methods",
        "_check_visual_refresher_state_alignment"
    )
    "legacy/checks-2d/check-client.sh" = @(
        "check-client-demo-prototype-visual-pass.py",
        "demo_prototype_visual_pass_check.gd"
    )
    "legacy/checks-2d/check-client.ps1" = @(
        "check-client-demo-prototype-visual-pass.ps1"
    )
    "legacy/checks-2d/check-client-flow.ps1" = @(
        "demo_prototype_visual_pass_check.gd"
    )
}

$errors = [System.Collections.Generic.List[string]]::new()

foreach ($relativePath in $requiredTextByFile.Keys) {
    $path = Join-Path $RepoRoot $relativePath
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) {
        $errors.Add("${relativePath}: missing file")
        continue
    }

    $content = Get-Content -LiteralPath $path -Raw -Encoding UTF8
    foreach ($requiredText in $requiredTextByFile[$relativePath]) {
        if (-not $content.Contains($requiredText)) {
            $errors.Add("${relativePath}: missing prototype visual pass text '${requiredText}'")
        }
    }
}

if ($errors.Count -gt 0) {
    foreach ($errorMessage in $errors) {
        Write-Error $errorMessage
    }
    exit 1
}

Write-Host "Client demo prototype visual pass checks passed."
