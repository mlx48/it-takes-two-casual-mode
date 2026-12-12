UCLASS()
class UCasualModeSettings : UObject
{
	// Per-player casual mode settings.
	// A-plan: whoever opens the pause menu edits only their own character,
	// so May and Cody each keep an independent copy of the three switches.
	float MayAimMultiplier = 1.f;
	float CodyAimMultiplier = 1.f;
	bool bMayInstantRevive = false;
	bool bCodyInstantRevive = false;
	bool bMayInfiniteJump = false;
	bool bCodyInfiniteJump = false;
}

UCasualModeSettings GetCasualModeSettings()
{
	UCasualModeSettings Settings = Cast<UCasualModeSettings>(UCasualModeSettings::StaticClass().DefaultObject);
	if (Settings == nullptr)
		return nullptr;

	// Guard against an uninitialized instance.
	if (Settings.MayAimMultiplier <= 0.f)
		Settings.MayAimMultiplier = 1.f;
	if (Settings.CodyAimMultiplier <= 0.f)
		Settings.CodyAimMultiplier = 1.f;

	return Settings;
}

bool IsCodyEnum(EHazePlayer Player)
{
	return Player == EHazePlayer::Cody;
}

bool IsCodyObject(AHazePlayerCharacter Player)
{
	return Player != nullptr && Player.IsCody();
}

// ---- Reads keyed by AHazePlayerCharacter (used by gameplay code) ----
float GetCasualAimMultiplier(AHazePlayerCharacter Player)
{
	UCasualModeSettings Settings = GetCasualModeSettings();
	if (Settings == nullptr)
		return 1.f;
	return IsCodyObject(Player) ? Settings.CodyAimMultiplier : Settings.MayAimMultiplier;
}

bool IsInstantReviveEnabled(AHazePlayerCharacter Player)
{
	UCasualModeSettings Settings = GetCasualModeSettings();
	if (Settings == nullptr)
		return false;
	return IsCodyObject(Player) ? Settings.bCodyInstantRevive : Settings.bMayInstantRevive;
}

bool IsInfiniteJumpEnabled(AHazePlayerCharacter Player)
{
	UCasualModeSettings Settings = GetCasualModeSettings();
	if (Settings == nullptr)
		return false;
	return IsCodyObject(Player) ? Settings.bCodyInfiniteJump : Settings.bMayInfiniteJump;
}

// ---- Reads keyed by EHazePlayer (used by the pause menu) ----
float GetCasualAimMultiplierFor(EHazePlayer Player)
{
	UCasualModeSettings Settings = GetCasualModeSettings();
	if (Settings == nullptr)
		return 1.f;
	return IsCodyEnum(Player) ? Settings.CodyAimMultiplier : Settings.MayAimMultiplier;
}

bool IsInstantReviveEnabledFor(EHazePlayer Player)
{
	UCasualModeSettings Settings = GetCasualModeSettings();
	if (Settings == nullptr)
		return false;
	return IsCodyEnum(Player) ? Settings.bCodyInstantRevive : Settings.bMayInstantRevive;
}

bool IsInfiniteJumpEnabledFor(EHazePlayer Player)
{
	UCasualModeSettings Settings = GetCasualModeSettings();
	if (Settings == nullptr)
		return false;
	return IsCodyEnum(Player) ? Settings.bCodyInfiniteJump : Settings.bMayInfiniteJump;
}

// ---- Writes keyed by EHazePlayer (used by the pause menu) ----
void SetCasualInstantReviveFor(EHazePlayer Player, bool bValue)
{
	UCasualModeSettings Settings = GetCasualModeSettings();
	if (Settings == nullptr)
		return;
	if (IsCodyEnum(Player))
		Settings.bCodyInstantRevive = bValue;
	else
		Settings.bMayInstantRevive = bValue;
}

void SetCasualAimMultiplierFor(EHazePlayer Player, float Value)
{
	UCasualModeSettings Settings = GetCasualModeSettings();
	if (Settings == nullptr)
		return;
	if (IsCodyEnum(Player))
		Settings.CodyAimMultiplier = Value;
	else
		Settings.MayAimMultiplier = Value;
}

void SetCasualInfiniteJumpFor(EHazePlayer Player, bool bValue)
{
	UCasualModeSettings Settings = GetCasualModeSettings();
	if (Settings == nullptr)
		return;
	if (IsCodyEnum(Player))
		Settings.bCodyInfiniteJump = bValue;
	else
		Settings.bMayInfiniteJump = bValue;
}
