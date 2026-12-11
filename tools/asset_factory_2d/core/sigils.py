"""Factory sigil IDs and tint parameters for authored game data."""


def ability_sigil(ability_id):
    return f"icon.sigil.ability.{ability_id}"


def artifact_sigil(artifact):
    """Resolve an artifact's icon field to a factory asset and its render parameters."""
    legacy = artifact["icon"]
    if legacy.startswith("icon_ab_"):
        return ability_sigil(legacy.removeprefix("icon_ab_")), {"tone": "gold"}
    if legacy == "icon_tower":
        return "icon.sigil.artifact._tower", {}
    if legacy.startswith("icon_ar_"):
        return f"icon.sigil.artifact.{legacy.removeprefix('icon_ar_').lower()}", {}
    raise ValueError(f"Unknown artifact icon {legacy!r}")
