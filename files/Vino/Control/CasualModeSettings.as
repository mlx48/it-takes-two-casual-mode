UCLASS()
class UCasualModeSettings : UObject
{
	float AimMultiplier = 1.f;
	bool bInstantRevive = false;
	bool bInfiniteJump = false;
}

UCasualModeSettings GetCasualModeSettings()
{
	UCasualModeSettings Settings = Cast<UCasualModeSettings>(UCasualModeSettings::StaticClass().DefaultObject);
	if (Settings == nullptr)
		return nullptr;

	// Guard against an uninitialized instance
	if (Settings.AimMultiplier <= 0.f)
	{
		Settings.AimMultiplier = 1.f;
		Settings.bInstantRevive = false;
		Settings.bInfiniteJump = false;
	}

	return Settings;
}

float GetCasualAimMultiplier()
{
	UCasualModeSettings Settings = GetCasualModeSettings();
	if (Settings == nullptr)
		return 1.f;
	return Settings.AimMultiplier;
}

bool IsInstantReviveEnabled()
{
	UCasualModeSettings Settings = GetCasualModeSettings();
	if (Settings == nullptr)
		return false;
	return Settings.bInstantRevive;
}

bool IsInfiniteJumpEnabled()
{
	UCasualModeSettings Settings = GetCasualModeSettings();
	if (Settings == nullptr)
		return false;
	return Settings.bInfiniteJump;
}

void SetCasualInstantRevive(bool bValue)
{
	UCasualModeSettings Settings = GetCasualModeSettings();
	if (Settings != nullptr)
		Settings.bInstantRevive = bValue;
}

void SetCasualAimMultiplier(float Value)
{
	UCasualModeSettings Settings = GetCasualModeSettings();
	if (Settings != nullptr)
		Settings.AimMultiplier = Value;
}

void SetCasualInfiniteJump(bool bValue)
{
	UCasualModeSettings Settings = GetCasualModeSettings();
	if (Settings != nullptr)
		Settings.bInfiniteJump = bValue;
}
