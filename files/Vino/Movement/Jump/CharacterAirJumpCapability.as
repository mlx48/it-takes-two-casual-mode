import Vino.Control.CasualModeSettings;
import Vino.Movement.Capabilities.Standard.CharacterMovementCapability;
import Vino.Movement.Helpers.MovementJumpHybridData;
import Vino.Movement.Jump.AirJumpsComponent;
import Rice.Math.MathStatics;
import Vino.Movement.Jump.CharacterJumpBufferComponent;

class UCharacterAirJumpCapability : UCharacterMovementCapability
{
	default CapabilityTags.Add(CapabilityTags::Movement);
	default CapabilityTags.Add(CapabilityTags::MovementInput);
	default CapabilityTags.Add(CapabilityTags::MovementAction);
	default CapabilityTags.Add(MovementSystemTags::GroundMovement);
	default CapabilityTags.Add(MovementSystemTags::Jump);
	default CapabilityTags.Add(MovementSystemTags::AirJump);

	default TickGroup = ECapabilityTickGroups::ActionMovement;
	default TickGroupOrder = 135;
	default SeperateInactiveTick(ECapabilityTickGroups::ActionMovement, 105);

	default CapabilityDebugCategory = CapabilityTags::Movement;

	// Internal Variables
	FMovementCharacterJumpHybridData JumpData;
	float JumpTime = 0.f;
	float JumpHeight = 0.f;
	bool bStartedDecending = false;
	bool bHoldingJump = false;

	// 飞行：按住跳跃时的持续爬升速度（手感可在此调整）
	const float FlightClimbSpeed = 800.f;

	// 飞行：空中横移速度
	const float FlightHorizontalSpeed = 1500.f;

	AHazePlayerCharacter Player;
	UCharacterAirJumpsComponent AirJumpsComp;
	UCharacterJumpBufferComponent JumpBuffer;

	UFUNCTION(BlueprintOverride)
	void Setup(FCapabilitySetupParams SetupParams)
	{
		Super::Setup(SetupParams);

		Player = Cast<AHazePlayerCharacter>(Owner);
		AirJumpsComp = UCharacterAirJumpsComponent::GetOrCreate(Owner);
		JumpBuffer = UCharacterJumpBufferComponent::GetOrCreate(Owner);
	}

	UFUNCTION(BlueprintOverride)
	EHazeNetworkActivation ShouldActivate() const
	{
		if (!MoveComp.CanCalculateMovement())
			return EHazeNetworkActivation::DontActivate;

		if (!WasActionStarted(ActionNames::MovementJump) && !JumpBuffer.IsJumpBuffered())
			return EHazeNetworkActivation::DontActivate;

		if (MoveComp.IsGrounded())
			return EHazeNetworkActivation::DontActivate;

		// Casual mode: ignore cooldown and grounded grace period while airborne
		if (IsInfiniteJumpEnabled())
			return EHazeNetworkActivation::ActivateUsingCrumb;

		float TimeSinceJump = Time::RealTimeSeconds - AirJumpsComp.JumpActivationRealTime;
		if (TimeSinceJump < AirJumpsComp.PostJumpDoubleJumpCooldown)
			return EHazeNetworkActivation::DontActivate;

		// Don't trigger during the grounded grace period
		if (!Owner.IsAnyCapabilityActive(MovementSystemTags::FloorJump) && MoveComp.IsWithinJumpGroundedGracePeriod())
			return EHazeNetworkActivation::DontActivate;

		if (!AirJumpsComp.CanJump())
			return EHazeNetworkActivation::DontActivate;		

		return EHazeNetworkActivation::ActivateUsingCrumb;
	}

	UFUNCTION(BlueprintOverride)
	EHazeNetworkDeactivation ShouldDeactivate() const
	{
		if(!MoveComp.CanCalculateMovement())
			return RemoteLocalControlCrumbDeactivation();
			
		if (!MoveComp.IsAirborne())
			return EHazeNetworkDeactivation::DeactivateUsingCrumb;

		if (MoveComp.UpHit.bBlockingHit)
			return EHazeNetworkDeactivation::DeactivateUsingCrumb;

		// 飞行：松开跳跃即退出，交还原生重力
		if (IsInfiniteJumpEnabled() && !IsActioning(ActionNames::MovementJump))
			return EHazeNetworkDeactivation::DeactivateUsingCrumb;

		// If any impulses are applied, cancel the jump
		FVector Impulse = FVector::ZeroVector;
		MoveComp.GetAccumulatedImpulse(Impulse);
		if (!Impulse.IsNearlyZero())
			return EHazeNetworkDeactivation::DeactivateUsingCrumb;

		// Reached terminal velocity
		if (JumpData.GetSpeed() <= -MoveComp.MaxFallSpeed)
			return EHazeNetworkDeactivation::DeactivateUsingCrumb;

		return EHazeNetworkDeactivation::DontDeactivate;
	}

	UFUNCTION(BlueprintOverride)
	void OnActivated(FCapabilityActivationParams ActivationParams)
	{	
		JumpBuffer.ConsumeJump();

		// Update velocity
		FVector MoveInput = GetAttributeVector(AttributeVectorNames::MovementDirection);
		FVector HorizontalVelocity = MoveComp.Velocity.ConstrainToPlane(MoveComp.WorldUp);
		if (MoveInput.IsNearlyZero())
		{
			float UninheritedVelocity = FMath::Max(HorizontalVelocity.Size() - MoveComp.JumpOffInheritedHorizontalVelocity.Size(), 0.f);
			HorizontalVelocity = HorizontalVelocity.GetSafeNormal() * FMath::Min(MoveComp.HorizontalAirSpeed, UninheritedVelocity);
			HorizontalVelocity += MoveComp.JumpOffInheritedHorizontalVelocity;
		}
		else
		{
			HorizontalVelocity = (MoveInput * MoveComp.HorizontalAirSpeed) + MoveComp.JumpOffInheritedHorizontalVelocity;
		}

		MoveComp.SetVelocity(HorizontalVelocity);
		JumpData.StartJump(MoveComp.JumpSettings.AirJumpImpulse + MoveComp.JumpOffInheritedVerticalVelocity.Size());
		MoveComp.OnJumpTrigger(MoveComp.JumpOffInheritedHorizontalVelocity, MoveComp.JumpOffInheritedVerticalVelocity.Size());

		float CurrentHeight = Owner.GetActorTransform().InverseTransformVector(Owner.GetActorLocation()).Z;

		// Camera should not normally move vertically during jump
		if (!AllowCameraVerticalMovement(CurrentHeight))
			Player.ApplyPivotLagSpeed(FVector(0.5f, 0.5f, 0.36f), this, EHazeCameraPriority::Low);

		Player.ApplyPivotLagMax(FVector(200.f, 200.f, 800.f), this, EHazeCameraPriority::Low);

		bStartedDecending = false;
		bHoldingJump = true;
		JumpHeight = CurrentHeight;
		JumpTime = Time::GetGameTimeSeconds();
	}

	UFUNCTION(BlueprintOverride)
	void OnDeactivated(FCapabilityDeactivationParams DeactivationParams)
	{	
		Player.ClearCameraSettingsByInstigator(this);
	}

	bool AllowCameraVerticalMovement(float CurrentHeight)
	{
		// Allow it to move if this is a second jump within a short duration which moved us vertically. 
		// This avoid a glitch where camera moves a bit after landing but does not complete movement until after second landing.
		if (Time::GetGameTimeSince(JumpTime) > 2.f)
			return false; 

		FTransform OwnerTransform = Owner.GetActorTransform();
		if (FMath::Abs(JumpHeight - CurrentHeight) < 100.f)
			return false;

		return true;
	}

	UFUNCTION(BlueprintOverride)
	void NotificationReceived(FName Notification, FCapabilityNotificationReceiveParams NotificationParams)
	{
		if(Notification == n"StartDecending")
		{
			bStartedDecending = true;
		}
	}

	void MakeFrameMovementData(FHazeFrameMovement& FrameMoveData, float DeltaTime)
	{
		if(HasControl())
		{
			FVector Input = GetAttributeVector(AttributeVectorNames::MovementDirection);
			FVector WorldUp = MoveComp.WorldUp;

			if (IsInfiniteJumpEnabled() && bHoldingJump)
			{
				// 飞行：水平直接给定目标速度（持续保持，不被基础空中运动拉回），垂直维持爬升
				FVector HorizontalDir = Input.ConstrainToPlane(WorldUp);
				FVector HorizontalVelocity = HorizontalDir.GetSafeNormal() * FlightHorizontalSpeed;
				FVector VerticalVelocity = WorldUp * FlightClimbSpeed;

				FrameMoveData.ApplyVelocity(HorizontalVelocity);
				FrameMoveData.ApplyVelocity(VerticalVelocity);
			}
			else
			{
				FrameMoveData.ApplyDelta(GetHorizontalAirDeltaMovement(DeltaTime, Input, MoveComp.HorizontalAirSpeed));
				FrameMoveData.ApplyVelocity(JumpData.CalculateJumpVelocity(DeltaTime, false, MoveComp));
			}

			FrameMoveData.ApplyAndConsumeImpulses();
		}
		else
		{
			FHazeActorReplicationFinalized ConsumedParams;
	 		CrumbComp.ConsumeCrumbTrailMovement(DeltaTime, ConsumedParams);
			FrameMoveData.ApplyConsumedCrumbData(ConsumedParams);		
		}

		FrameMoveData.OverrideStepUpHeight(0.f);
		FrameMoveData.OverrideStepDownHeight(0.f);
		FrameMoveData.ApplyTargetRotationDelta();
	}

	UFUNCTION(BlueprintOverride)
	void TickActive(float DeltaTime)
	{
		AirJumpsComp.ConsumeJump();

		// 记录跳跃键是否仍被按住（飞行爬升依据）
		bHoldingJump = IsActioning(ActionNames::MovementJump);

		// Finalize Movement
		FHazeFrameMovement ThisFrameMove = MoveComp.MakeFrameMovement(n"DoubleJump");
		MakeFrameMovementData(ThisFrameMove, DeltaTime);			

		// Sign used to see if we're ascending or falling
		const int VertSign = FMath::Sign(JumpData.GetSpeed());
		FName RequestTag = NAME_None;
		if (!bStartedDecending && VertSign <= 0.f)
		{
			TriggerNotification(n"StartDecending");
		}

		MoveCharacter(ThisFrameMove, n"DoubleJump");
		CrumbComp.LeaveMovementCrumb();

		if(IsDebugActive())
		{
			FVector PlayerLocation = Player.ActorLocation;
			FVector PreviousLocation = PlayerLocation - ThisFrameMove.MovementDelta;

			float SpeedAlpha = MoveComp.Velocity.ConstrainToDirection(MoveComp.WorldUp).Size() / MoveComp.MaxFallSpeed;

			TArray<FLinearColor> Colors;
			Colors.Add(FLinearColor::Red);
			Colors.Add(FLinearColor::Yellow);
			Colors.Add(FLinearColor::Green);
			FLinearColor Color = LerpColors(Colors, SpeedAlpha);

			System::DrawDebugLine(PreviousLocation, PlayerLocation, Color, 6.f, 3.f);
		}		
	}

	void CalculatePeakHeight()
	{
		// Not accurate - doesnt take into consideration variable gravity
		float MaxHeight = FMath::Square(MoveComp.JumpSettings.AirJumpImpulse) / (2 * MoveComp.GravityMagnitude);
		System::DrawDebugPoint(Player.CapsuleComponent.WorldLocation + FVector(0.f, 0.f, Player.CapsuleComponent.CapsuleHalfHeight) + (MoveComp.WorldUp * MaxHeight), 5.f, FLinearColor::Red, 10.f);
	}
};
